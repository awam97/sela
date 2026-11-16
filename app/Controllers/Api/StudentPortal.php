<?php

namespace App\Controllers\Api;

use App\Libraries\ApiToken;

/**
 * Endpoints for a signed-in student: home, digital ID card, results,
 * attendance, homework, timetable and invoices. Students only ever see
 * their own records.
 */
class StudentPortal extends BaseApiController
{
    /**
     * GET /api/student/home
     */
    public function home()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $card = $this->card();
        $year = $this->currentYear();
        $results = $this->studentResults($this->userId(), $year, $card['class_id']);
        $attendance = $this->attendanceRate();
        $homework = $this->homeworkRows(true, 5);

        return $this->ok([
            'card'  => $card,
            'stats' => [
                'attendance_rate'   => $attendance,
                'average'           => $results['average'],
                'grade'             => $results['grade'],
                'upcoming_homework' => count($homework),
            ],
            'homework' => $homework,
        ]);
    }

    /**
     * GET /api/student/id-card
     * Data for the digital student ID. qr_payload is what the staff scanner reads.
     */
    public function idCard()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        return $this->ok(['card' => $this->card()]);
    }

    /**
     * GET /api/student/results?year=
     */
    public function results()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $year = $this->currentYear();
        $enrol = $this->enrolment($this->userId(), $year);
        $results = $this->studentResults($this->userId(), $year, $enrol ? (int) $enrol['class_id'] : null);

        // Component names (e.g. الفترة الأولى / الفترة الثانية / النهائي) for the term tabs.
        $components = [];
        foreach ($results['subjects'] as $s) {
            foreach ($s['components'] as $c) {
                $components[$c['name']] = true;
            }
        }

        return $this->ok(['year' => $year, 'components' => array_keys($components)] + $results);
    }

    /**
     * GET /api/student/results/print-link
     * Short-lived signed URL of a printable marksheet (open in a browser to save as PDF).
     */
    public function resultsPrintLink()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $expires = time() + 600;
        $sig = ApiToken::signPayload(['k' => 'results', 'id' => $this->userId(), 'year' => $this->currentYear(), 'exp' => $expires]);
        return $this->ok([
            'url'        => site_url('api/student/results/print') . '?sig=' . rawurlencode($sig),
            'expires_at' => $expires,
        ]);
    }

    /**
     * GET /api/student/results/print?sig=
     * Printable HTML marksheet. Authorised by the signed link only.
     */
    public function resultsPrint()
    {
        $payload = ApiToken::readPayload((string) $this->request->getGet('sig'));
        if (!$payload || ($payload['k'] ?? '') !== 'results') {
            return $this->response->setStatusCode(403)->setBody('<h2 dir="rtl">انتهت صلاحية الرابط</h2>');
        }
        $studentId = (int) $payload['id'];
        $year = (string) $payload['year'];
        $student = $this->db->table('student')->where('student_id', $studentId)->get()->getRowArray();
        if (!$student) {
            return $this->response->setStatusCode(404)->setBody('<h2 dir="rtl">الطالب غير موجود</h2>');
        }
        $school = $this->db->table('schools')->where('ID', $student['school'])->get()->getRowArray();
        $enrol = $this->enrolment($studentId, $year);
        $results = $this->studentResults($studentId, $year, $enrol ? (int) $enrol['class_id'] : null);

        $e = fn ($v) => esc((string) $v);
        $rows = '';
        foreach ($results['subjects'] as $s) {
            $rows .= '<tr><td>' . $e($s['name']) . '</td><td>' . ($s['total_obtained'] === null ? '—' : $e($s['total_obtained'])) . '</td><td>' . $e($s['total_possible']) . '</td><td>' . ($s['passed'] === null ? '—' : ($s['passed'] ? 'ناجح' : 'راسب')) . '</td></tr>';
        }
        $html = '<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>كشف الدرجات</title>'
            . '<style>body{font-family:Tahoma,Arial,sans-serif;color:#0F1B3D;margin:24px}h1{color:#192A56;font-size:22px;margin:0 0 4px}p{margin:2px 0;color:#3A4560}table{width:100%;border-collapse:collapse;margin-top:16px}th,td{border:1px solid #E6E9EF;padding:8px;text-align:right}th{background:#192A56;color:#fff}.sum{margin-top:12px;font-weight:bold}@media print{button{display:none}}</style></head><body>'
            . '<h1>' . $e($school['name'] ?? '') . ' — كشف الدرجات</h1>'
            . '<p>الطالب: ' . $e($student['name']) . ' · رقم القيد ' . $e($studentId) . '</p>'
            . '<p>الصف: ' . $e($enrol['class_name'] ?? '') . ' ' . $e($enrol['section_name'] ?? '') . ' · العام الدراسي ' . $e($year) . '</p>'
            . '<table><thead><tr><th>المادة</th><th>الدرجة</th><th>من</th><th>النتيجة</th></tr></thead><tbody>' . $rows . '</tbody></table>'
            . '<p class="sum">المعدل العام: ' . ($results['average'] === null ? '—' : $e($results['average']) . '% (' . $e($results['grade']) . ')') . '</p>'
            . '<button onclick="window.print()">طباعة / حفظ PDF</button></body></html>';

        return $this->response->setHeader('Content-Type', 'text/html; charset=utf-8')->setBody($html);
    }

    /**
     * GET /api/student/attendance?limit=30
     */
    public function attendance()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $limit = max(1, min(180, (int) ($this->input('limit') ?? 30)));
        $summary = $this->attendanceSummary($this->userId(), $limit);
        $counts = ['present' => 0, 'absent' => 0, 'late' => 0, 'excused' => 0];
        $names = [1 => 'present', 2 => 'absent', 3 => 'late', 4 => 'excused'];
        foreach ($summary['records'] as $r) {
            if (isset($names[$r['status']])) {
                $counts[$names[$r['status']]]++;
            }
        }
        return $this->ok(['rate' => $summary['rate'], 'counts' => $counts, 'records' => $summary['records']]);
    }

    /**
     * GET /api/student/homework?upcoming=1
     */
    public function homework()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        return $this->ok(['homework' => $this->homeworkRows((bool) $this->input('upcoming'), 100)]);
    }

    /**
     * GET /api/student/schedule
     * Weekly timetable of the student's class/section, grouped by day.
     */
    public function schedule()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $year = $this->currentYear();
        $enrol = $this->enrolment($this->userId(), $year);
        $days = ['saturday' => [], 'sunday' => [], 'monday' => [], 'tuesday' => [], 'wednesday' => [], 'thursday' => []];
        if ($enrol) {
            $rows = $this->db->table('class_routine r')
                ->select('r.*, sub.name as subject_name, t.name as teacher_name')
                ->join('subject sub', 'sub.subject_id = r.subject_id', 'left')
                ->join('teacher t', 't.teacher_id = sub.teacher_id', 'left')
                ->where('r.class_id', $enrol['class_id'])
                ->where('r.section_id', $enrol['section_id'])
                ->where('r.year', $year)
                ->get()->getResultArray();
            foreach ($rows as $r) {
                $day = strtolower((string) $r['day']);
                $h = (int) $r['time_start'];
                if (strtolower((string) ($r['am_pm'] ?? '')) === 'pm' && $h < 12) {
                    $h += 12;
                }
                $he = (int) $r['time_end'];
                if (strtolower((string) ($r['am_pm'] ?? '')) === 'pm' && $he < 12) {
                    $he += 12;
                }
                $days[$day][] = [
                    'subject_name' => $r['subject_name'],
                    'teacher_name' => $r['teacher_name'],
                    'start'        => sprintf('%02d:%02d', $h, (int) $r['time_start_min']),
                    'end'          => sprintf('%02d:%02d', $he, (int) $r['time_end_min']),
                ];
            }
            foreach ($days as &$list) {
                usort($list, fn ($a, $b) => strcmp($a['start'], $b['start']));
            }
            unset($list);
        }
        return $this->ok(['days' => $days]);
    }

    /**
     * GET /api/student/invoices
     */
    public function invoices()
    {
        if ($err = $this->requireAuth(['student'])) {
            return $err;
        }
        $rows = $this->db->table('invoice')
            ->where('student_id', $this->userId())
            ->where('year', $this->currentYear())
            ->orderBy('invoice_id', 'DESC')
            ->get()->getResultArray();
        $total = $paid = $due = 0.0;
        $out = [];
        foreach ($rows as $r) {
            $total += (float) $r['amount'];
            $paid += (float) $r['amount_paid'];
            $due += max(0, (float) $r['due']);
            $out[] = [
                'invoice_id'  => (int) $r['invoice_id'],
                'title'       => $r['title'],
                'description' => $r['description'],
                'amount'      => (float) $r['amount'],
                'amount_paid' => (float) $r['amount_paid'],
                'due'         => (float) $r['due'],
                'status'      => School::invoiceStatus($r),
                'created_at'  => $r['creation_timestamp'] ? date('Y-m-d', (int) $r['creation_timestamp']) : null,
            ];
        }
        return $this->ok(['summary' => ['total' => $total, 'paid' => $paid, 'due' => $due], 'currency' => 'د.ل', 'invoices' => $out]);
    }

    // ------------------------------------------------------------------

    private function card(): array
    {
        $student = $this->user();
        $year = $this->currentYear();
        $enrol = $this->enrolment($this->userId(), $year);
        $school = $this->school();
        return [
            'student_id'   => $this->userId(),
            'name'         => $student['name'] ?? '',
            'school_name'  => $school['name'] ?? null,
            'year'         => $year,
            'class_id'     => $enrol ? (int) $enrol['class_id'] : null,
            'class_name'   => $enrol['class_name'] ?? null,
            'section_id'   => $enrol ? (int) $enrol['section_id'] : null,
            'section_name' => $enrol['section_name'] ?? null,
            'image_url'    => $this->studentImageUrl($this->userId()),
            'active'       => (int) ($student['activate'] ?? 0) === 1,
            // Same value printed on the web access/entrance cards, so the staff scanner reads both.
            'qr_payload'   => (string) $this->userId(),
        ];
    }

    private function attendanceRate(): ?float
    {
        $row = $this->db->table('attendance')
            ->select('COUNT(*) as n, SUM(CASE WHEN status IN (1,3) THEN 1 ELSE 0 END) as present')
            ->where('student_id', $this->userId())
            ->where('year', $this->currentYear())
            ->get()->getRowArray();
        $n = (int) ($row['n'] ?? 0);
        return $n ? round(((int) $row['present']) * 100 / $n, 1) : null;
    }

    private function homeworkRows(bool $upcomingOnly, int $limit): array
    {
        $enrol = $this->enrolment($this->userId(), $this->currentYear());
        if (!$enrol) {
            return [];
        }
        $builder = $this->db->table('homeworks h')
            ->select('h.ID as id, h.title, h.description, h.timestamp, h.subject_id, h.class_id, sub.name as subject_name, t.name as teacher_name')
            ->join('subject sub', 'sub.subject_id = h.subject_id', 'left')
            ->join('teacher t', 't.teacher_id = sub.teacher_id', 'left')
            ->where('h.class_id', $enrol['class_id'])
            ->where('h.year', $this->currentYear());
        if ($upcomingOnly) {
            $builder->where('h.timestamp >=', strtotime('today'))->orderBy('h.timestamp', 'ASC');
        } else {
            $builder->orderBy('h.timestamp', 'DESC');
        }
        return array_map(fn ($h) => [
            'id'           => (int) $h['id'],
            'title'        => $h['title'],
            'description'  => $h['description'],
            'due_date'     => $h['timestamp'] ? date('Y-m-d', (int) $h['timestamp']) : null,
            'subject_name' => $h['subject_name'],
            'teacher_name' => $h['teacher_name'],
        ], $builder->limit($limit)->get()->getResultArray());
    }
}
