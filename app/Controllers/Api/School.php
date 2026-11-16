<?php

namespace App\Controllers\Api;

use App\Libraries\ApiToken;

/**
 * School-staff endpoints (school admin, teacher, super admin with ?school_id=)
 * that the mobile screens need beyond the original MobileApi set.
 */
class School extends BaseApiController
{
    private const STAFF = ['admin', 'teacher', 'super_admin'];

    /**
     * GET /api/classes
     * Classes with their sections, for pickers (attendance, marks, students filter).
     */
    public function classes()
    {
        if ($err = $this->requireAuth(self::STAFF)) {
            return $err;
        }
        $schoolId = $this->schoolId();
        if (!$schoolId) {
            return $this->fail('يرجى تحديد المدرسة (school_id)');
        }
        $year = $this->currentYear();

        $classes = $this->db->table('class')->where('school', $schoolId)->orderBy('name', 'ASC')->get()->getResultArray();
        $sections = $this->db->table('section')->where('school', $schoolId)->orderBy('name', 'ASC')->get()->getResultArray();
        $counts = $this->db->table('enroll')
            ->select('class_id, section_id, COUNT(*) as n')
            ->where('school', $schoolId)->where('year', $year)
            ->groupBy(['class_id', 'section_id'])
            ->get()->getResultArray();
        $countMap = [];
        foreach ($counts as $c) {
            $countMap[$c['class_id']][$c['section_id']] = (int) $c['n'];
        }

        $out = [];
        foreach ($classes as $c) {
            $secs = [];
            foreach ($sections as $s) {
                if ((int) $s['class_id'] === (int) $c['class_id']) {
                    $secs[] = [
                        'section_id'     => (int) $s['section_id'],
                        'name'           => $s['name'],
                        'students_count' => $countMap[$c['class_id']][$s['section_id']] ?? 0,
                    ];
                }
            }
            $out[] = [
                'class_id'       => (int) $c['class_id'],
                'name'           => $c['name'],
                'students_count' => array_sum($countMap[$c['class_id']] ?? []),
                'sections'       => $secs,
            ];
        }

        return $this->ok(['current_year' => $year, 'classes' => $out]);
    }

    /**
     * GET /api/students/(:num)
     * Full student profile: details, guardian, enrolment, recent attendance,
     * results summary and balance.
     */
    public function student($id)
    {
        if ($err = $this->requireAuth(self::STAFF)) {
            return $err;
        }
        $student = $this->studentInScope((int) $id);
        if (!$student) {
            return $this->fail('الطالب غير موجود', 404);
        }
        $year = $this->currentYearFor((int) $student['school']);
        $enrol = $this->enrolment((int) $id, $year);

        $parent = null;
        if (!empty($student['parent_id']) && $this->db->tableExists('users')) {
            $p = $this->db->table('users')->where('id', $student['parent_id'])->get()->getRowArray();
            if ($p) {
                $parent = ['name' => $p['name'] ?? null, 'phone' => $p['phone'] ?? null];
            }
        }

        $results = $this->studentResults((int) $id, $year, $enrol ? (int) $enrol['class_id'] : null);
        $balance = $this->db->table('invoice')
            ->select('COALESCE(SUM(amount),0) as total, COALESCE(SUM(amount_paid),0) as paid, COALESCE(SUM(due),0) as due')
            ->where('student_id', $id)->where('year', $year)
            ->get()->getRowArray();

        return $this->ok([
            'student' => [
                'id'            => (int) $student['student_id'],
                'name'          => $student['name'],
                'phone'         => $student['phone'] ?? null,
                'sex'           => $student['sex'] ?? null,
                'username'      => $student['username'] ?? null,
                'mother'        => $student['mother'] ?? null,
                'nationalid'    => $student['nationalid'] ?? null,
                'birthday'      => $student['birthday'] ?? null,
                'active'        => (int) ($student['activate'] ?? 0) === 1,
                'activate_date' => $student['activate_date'] ?? null,
                'image_url'     => $this->studentImageUrl((int) $student['student_id']),
                'class_id'      => $enrol ? (int) $enrol['class_id'] : null,
                'class_name'    => $enrol['class_name'] ?? null,
                'section_id'    => $enrol ? (int) $enrol['section_id'] : null,
                'section_name'  => $enrol['section_name'] ?? null,
                'year'          => $year,
                'qr_payload'    => (string) $student['student_id'],
            ],
            'guardian'   => $parent,
            'attendance' => $this->attendanceSummary((int) $id, 10),
            'results'    => [
                'average'        => $results['average'],
                'grade'          => $results['grade'],
                'passed_count'   => $results['passed_count'],
                'subjects_count' => $results['subjects_count'],
            ],
            'finance' => [
                'total' => (float) ($balance['total'] ?? 0),
                'paid'  => (float) ($balance['paid'] ?? 0),
                'due'   => (float) ($balance['due'] ?? 0),
            ],
        ]);
    }

    /**
     * GET /api/attendance?class_id=&section_id=&date=YYYY-MM-DD
     * Roster for the attendance screen with any statuses already saved that day.
     */
    public function roster()
    {
        if ($err = $this->requireAuth(self::STAFF)) {
            return $err;
        }
        $classId = (int) $this->input('class_id');
        $sectionId = (int) $this->input('section_id');
        $date = self::validDate($this->input('date'));
        if (!$classId || !$sectionId || !$date) {
            return $this->fail('الصف والفصل والتاريخ (YYYY-MM-DD) مطلوبة');
        }
        $schoolId = $this->schoolId();
        if (!$this->classInSchool($classId, $schoolId)) {
            return $this->fail('الصف غير موجود', 404);
        }
        $year = $this->currentYear();

        $students = $this->db->table('enroll e')
            ->select('s.student_id, s.name')
            ->join('student s', 's.student_id = e.student_id')
            ->where(['e.class_id' => $classId, 'e.section_id' => $sectionId, 'e.school' => $schoolId, 'e.year' => $year])
            ->orderBy('s.name', 'ASC')
            ->get()->getResultArray();

        $ids = array_column($students, 'student_id');
        $existing = [];
        if ($ids) {
            $rows = $this->db->table('attendance')
                ->whereIn('student_id', $ids)
                ->where('timestamp', strtotime($date))
                ->where('school', $schoolId)
                ->get()->getResultArray();
            $existing = array_column($rows, null, 'student_id');
        }

        $summary = [1 => 0, 2 => 0, 3 => 0, 4 => 0];
        $out = [];
        foreach ($students as $s) {
            $rec = $existing[$s['student_id']] ?? null;
            $status = $rec ? (int) $rec['status'] : null;
            if ($status && isset($summary[$status])) {
                $summary[$status]++;
            }
            $out[] = [
                'student_id' => (int) $s['student_id'],
                'name'       => $s['name'],
                'image_url'  => $this->studentImageUrl((int) $s['student_id']),
                'status'     => $status,
                'notes'      => $rec['notes'] ?? '',
            ];
        }

        return $this->ok([
            'date'     => $date,
            'year'     => $year,
            'saved'    => count($existing) > 0,
            'summary'  => ['present' => $summary[1], 'absent' => $summary[2], 'late' => $summary[3], 'excused' => $summary[4], 'total' => count($out)],
            'statuses' => [['value' => 1, 'label' => 'حاضر'], ['value' => 2, 'label' => 'غائب'], ['value' => 3, 'label' => 'متأخر'], ['value' => 4, 'label' => 'بعذر']],
            'students' => $out,
        ]);
    }

    /**
     * POST /api/attendance/scan  { qr | student_id, status? (default 1), date? }
     * Marks one student from a scanned ID card and returns what the scan screen shows.
     */
    public function scan()
    {
        if ($err = $this->requireAuth(self::STAFF)) {
            return $err;
        }
        $raw = trim((string) ($this->input('qr') ?? $this->input('student_id') ?? ''));
        $studentId = ctype_digit($raw) ? (int) $raw : 0;
        if (!$studentId) {
            return $this->fail('رمز الطالب غير صالح');
        }
        $status = (int) ($this->input('status') ?? 1);
        if (!in_array($status, [1, 2, 3, 4], true)) {
            return $this->fail('حالة الحضور غير صالحة');
        }
        $date = self::validDate($this->input('date'));
        if (!$date) {
            return $this->fail('صيغة التاريخ غير صالحة (YYYY-MM-DD)');
        }

        $student = $this->studentInScope($studentId);
        if (!$student) {
            return $this->fail('لم يتم العثور على طالب بهذا الرمز في مدرستك', 404);
        }
        $schoolId = (int) $student['school'];
        $year = $this->currentYearFor($schoolId);
        $enrol = $this->enrolment($studentId, $year);

        $this->writeAttendance($studentId, $date, $status, (string) ($this->input('notes') ?? ''), $schoolId, $year,
            $enrol ? (int) $enrol['class_id'] : null, $enrol ? (int) $enrol['section_id'] : null);

        return $this->ok([
            'student' => [
                'id'           => $studentId,
                'name'         => $student['name'],
                'class_name'   => $enrol['class_name'] ?? null,
                'section_name' => $enrol['section_name'] ?? null,
                'image_url'    => $this->studentImageUrl($studentId),
            ],
            'attendance' => [
                'date'        => $date,
                'status'      => $status,
                'recorded_at' => date('H:i'),
            ],
            'recent' => $this->attendanceSummary($studentId, 10),
        ], 'تم تسجيل الحضور');
    }

    /**
     * GET /api/finance/summary
     * Totals for the finance screen header and filter chips.
     */
    public function financeSummary()
    {
        if ($err = $this->requireAuth(['admin', 'super_admin'])) {
            return $err;
        }
        $schoolId = $this->schoolId();
        if (!$schoolId) {
            return $this->fail('يرجى تحديد المدرسة (school_id)');
        }
        return $this->ok(['summary' => $this->invoiceSummary($schoolId, $this->currentYear()), 'currency' => 'د.ل']);
    }

    /**
     * GET /api/finance/invoice/(:num)/print-link
     * Short-lived signed URL the app can open in a browser to print/save the invoice.
     */
    public function invoicePrintLink($id)
    {
        if ($err = $this->requireAuth(['admin', 'super_admin', 'student'])) {
            return $err;
        }
        $invoice = $this->db->table('invoice')->where('invoice_id', (int) $id)->get()->getRowArray();
        if (!$invoice) {
            return $this->fail('الفاتورة غير موجودة', 404);
        }
        if ($this->role() === 'student' && (int) $invoice['student_id'] !== $this->userId()) {
            return $this->fail('الفاتورة غير موجودة', 404);
        }
        if ($this->role() === 'admin' && (int) $invoice['school'] !== $this->schoolId()) {
            return $this->fail('الفاتورة غير موجودة', 404);
        }
        $expires = time() + 600;
        $sig = ApiToken::signPayload(['k' => 'invoice', 'id' => (int) $id, 'exp' => $expires]);
        return $this->ok([
            'url'        => site_url('api/finance/invoice/print/' . (int) $id) . '?sig=' . rawurlencode($sig),
            'expires_at' => $expires,
        ]);
    }

    /**
     * GET /api/homework?class_id=
     * Teachers see homework for their own subjects, admins the whole school.
     */
    public function homework()
    {
        if ($err = $this->requireAuth(self::STAFF)) {
            return $err;
        }
        $schoolId = $this->schoolId();
        $builder = $this->db->table('homeworks h')
            ->select('h.ID as id, h.title, h.description, h.timestamp, h.subject_id, h.class_id, sub.name as subject_name, c.name as class_name')
            ->join('subject sub', 'sub.subject_id = h.subject_id', 'left')
            ->join('class c', 'c.class_id = h.class_id', 'left')
            ->where('h.school', $schoolId)
            ->where('h.year', $this->currentYear());
        if ($classId = (int) $this->input('class_id')) {
            $builder->where('h.class_id', $classId);
        }
        if ($this->role() === 'teacher') {
            $builder->where('sub.teacher_id', $this->userId());
        }
        if ($this->input('upcoming')) {
            $builder->where('h.timestamp >=', strtotime('today'));
        }
        $rows = $builder->orderBy('h.timestamp', 'DESC')->limit(200)->get()->getResultArray();

        return $this->ok(['homework' => array_map([$this, 'formatHomework'], $rows)]);
    }

    /**
     * POST /api/homework/create  { class_id, subject_id, title, description?, date }
     */
    public function createHomework()
    {
        if ($err = $this->requireAuth(['admin', 'teacher'])) {
            return $err;
        }
        $classId = (int) $this->input('class_id');
        $subjectId = (int) $this->input('subject_id');
        $title = trim((string) $this->input('title', ''));
        $date = self::validDate($this->input('date'));
        if (!$classId || !$subjectId || $title === '' || !$date) {
            return $this->fail('الصف والمادة والعنوان والتاريخ مطلوبة');
        }
        $subject = $this->subjectInScope($subjectId);
        if (!$subject || (int) $subject['class_id'] !== $classId) {
            return $this->fail('المادة غير موجودة أو ليست من موادك', 404);
        }

        $this->db->table('homeworks')->insert([
            'title'       => $title,
            'description' => (string) $this->input('description', ''),
            'timestamp'   => strtotime($date),
            'subject_id'  => $subjectId,
            'class_id'    => $classId,
            'school'      => $this->schoolId(),
            'year'        => $this->currentYear(),
        ]);

        return $this->ok(['id' => (int) $this->db->insertID()], 'تم إضافة الواجب بنجاح');
    }

    /**
     * POST /api/homework/delete/(:num)
     */
    public function deleteHomework($id)
    {
        if ($err = $this->requireAuth(['admin', 'teacher'])) {
            return $err;
        }
        $hw = $this->db->table('homeworks')->where('ID', (int) $id)->where('school', $this->schoolId())->get()->getRowArray();
        if (!$hw || !$this->subjectInScope((int) $hw['subject_id'])) {
            return $this->fail('الواجب غير موجود', 404);
        }
        $this->db->table('homeworks')->where('ID', (int) $id)->delete();
        return $this->ok([], 'تم حذف الواجب');
    }

    // ------------------------------------------------------------------

    private function currentYearFor(int $schoolId): string
    {
        if ($this->role() !== 'super_admin' || $schoolId === $this->schoolId()) {
            return $this->currentYear();
        }
        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        return (string) ($school['year'] ?? '2025-2026');
    }

    private function classInSchool(int $classId, int $schoolId): bool
    {
        return $this->db->table('class')->where('class_id', $classId)->where('school', $schoolId)->countAllResults() > 0;
    }

    /** Subject in the caller's school; teachers only their own subjects. */
    private function subjectInScope(int $subjectId): ?array
    {
        $builder = $this->db->table('subject')->where('subject_id', $subjectId)->where('school', $this->schoolId());
        if ($this->role() === 'teacher') {
            $builder->where('teacher_id', $this->userId());
        }
        return $builder->get()->getRowArray() ?: null;
    }

    public function formatHomework(array $h): array
    {
        return [
            'id'           => (int) $h['id'],
            'title'        => $h['title'],
            'description'  => $h['description'],
            'due_date'     => $h['timestamp'] ? date('Y-m-d', (int) $h['timestamp']) : null,
            'subject_id'   => (int) $h['subject_id'],
            'subject_name' => $h['subject_name'] ?? null,
            'class_id'     => (int) $h['class_id'],
            'class_name'   => $h['class_name'] ?? null,
        ];
    }

    private function invoiceSummary(int $schoolId, string $year): array
    {
        $rows = $this->db->table('invoice')
            ->select('amount, amount_paid, due')
            ->where('school', $schoolId)->where('year', $year)
            ->get()->getResultArray();
        $s = ['total' => 0.0, 'collected' => 0.0, 'remaining' => 0.0, 'count' => count($rows), 'paid' => 0, 'partial' => 0, 'unpaid' => 0];
        foreach ($rows as $r) {
            $s['total'] += (float) $r['amount'];
            $s['collected'] += (float) $r['amount_paid'];
            $s['remaining'] += max(0, (float) $r['due']);
            $s[self::invoiceStatus($r)]++;
        }
        return $s;
    }

    public static function invoiceStatus(array $invoice): string
    {
        if ((float) $invoice['due'] <= 0) {
            return 'paid';
        }
        return (float) $invoice['amount_paid'] > 0 ? 'partial' : 'unpaid';
    }
}
