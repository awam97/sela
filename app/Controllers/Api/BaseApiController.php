<?php

namespace App\Controllers\Api;

use App\Libraries\ApiToken;
use CodeIgniter\Controller;
use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;
use Psr\Log\LoggerInterface;

/**
 * Shared plumbing for the mobile API controllers: CORS, JSON input,
 * bearer-token authentication, role checks and school/year context.
 *
 * Every response keeps the shape the Flutter app already uses:
 *   { "status": "success", ...data }  or  { "status": "error", "message": "..." }
 */
abstract class BaseApiController extends Controller
{
    protected $db;
    protected ApiToken $tokens;

    /** Set by requireAuth() */
    protected ?array $auth = null;

    private ?array $jsonCache = null;
    private array $fieldCache = [];

    public function initController(RequestInterface $request, ResponseInterface $response, LoggerInterface $logger)
    {
        parent::initController($request, $response, $logger);
        $this->db = \Config\Database::connect();
        $this->tokens = new ApiToken($this->db);

        $this->response->setHeader('Access-Control-Allow-Origin', '*');
        $this->response->setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, X-Requested-With');
        $this->response->setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    }

    // ------------------------------------------------------------------
    // Responses
    // ------------------------------------------------------------------

    protected function ok(array $data = [], ?string $message = null): ResponseInterface
    {
        $body = ['status' => 'success'];
        if ($message !== null) {
            $body['message'] = $message;
        }
        return $this->response->setJSON($body + $data);
    }

    protected function fail(string $message, int $code = 400, array $extra = []): ResponseInterface
    {
        return $this->response->setJSON(['status' => 'error', 'message' => $message] + $extra)->setStatusCode($code);
    }

    // ------------------------------------------------------------------
    // Input
    // ------------------------------------------------------------------

    /** Reads a field from a JSON body, form body or query string. */
    protected function input(string $key, $default = null)
    {
        if ($this->jsonCache === null) {
            $decoded = json_decode((string) $this->request->getBody(), true);
            $this->jsonCache = is_array($decoded) ? $decoded : [];
        }
        if (array_key_exists($key, $this->jsonCache)) {
            return $this->jsonCache[$key];
        }
        $value = $this->request->getPost($key);
        if ($value !== null) {
            return $value;
        }
        $value = $this->request->getGet($key);
        return $value ?? $default;
    }

    // ------------------------------------------------------------------
    // Auth
    // ------------------------------------------------------------------

    protected function bearerToken(): string
    {
        $header = $this->request->getHeaderLine('Authorization');
        if ($header === '') {
            $header = (string) ($this->request->getServer('HTTP_AUTHORIZATION') ?? $this->request->getServer('REDIRECT_HTTP_AUTHORIZATION') ?? '');
        }
        if (preg_match('/Bearer\s+(\S+)/i', $header, $m)) {
            return $m[1];
        }
        return '';
    }

    /**
     * Authenticates the request. Returns null on success (and fills $this->auth),
     * or an error response to return straight away.
     *
     * @param string[]|null $roles roles allowed to call the endpoint (null = any signed-in user)
     */
    protected function requireAuth(?array $roles = null): ?ResponseInterface
    {
        $session = $this->tokens->verify($this->bearerToken());
        if (!$session) {
            return $this->fail('غير مصرح لك بالوصول. يرجى تسجيل الدخول مجدداً', 401, ['code' => 'unauthenticated']);
        }
        if ($roles !== null && !in_array($session['role'], $roles, true)) {
            return $this->fail('ليست لديك صلاحية لهذا الإجراء', 403, ['code' => 'forbidden']);
        }
        $this->auth = $session;
        return null;
    }

    protected function role(): string
    {
        return $this->auth['role'] ?? '';
    }

    protected function userId(): int
    {
        return (int) ($this->auth['user_id'] ?? 0);
    }

    protected function user(): array
    {
        return $this->auth['user'] ?? [];
    }

    /**
     * The school the caller works in. Super admins may pass ?school_id=.
     */
    protected function schoolId(): int
    {
        if ($this->role() === 'super_admin') {
            return (int) ($this->input('school_id') ?? 0);
        }
        return (int) ($this->user()['school'] ?? 0);
    }

    protected function school(): ?array
    {
        $id = $this->schoolId();
        if (!$id) {
            return null;
        }
        return $this->db->table('schools')->where('ID', $id)->get()->getRowArray() ?: null;
    }

    /**
     * Academic year in use: the school's current year, or ?year= when it is
     * one of the years the school has enrolments for.
     */
    protected function currentYear(): string
    {
        $school = $this->school();
        $default = $school['year'] ?? '2025-2026';
        $requested = trim((string) ($this->input('year') ?? ''));
        if ($requested !== '' && $requested !== $default && in_array($requested, $this->availableYears(), true)) {
            return $requested;
        }
        return (string) $default;
    }

    protected function availableYears(): array
    {
        $builder = $this->db->table('enroll')->select('year')->distinct();
        if ($this->schoolId()) {
            $builder->where('school', $this->schoolId());
        }
        $years = array_values(array_filter(array_column($builder->get()->getResultArray(), 'year')));
        $school = $this->school();
        if ($school && !in_array($school['year'], $years, true)) {
            $years[] = $school['year'];
        }
        rsort($years);
        return $years;
    }

    /**
     * Returns the student row if the caller may see/act on them, else null.
     */
    protected function studentInScope(int $studentId): ?array
    {
        $student = $this->db->table('student')->where('student_id', $studentId)->get()->getRowArray();
        if (!$student) {
            return null;
        }
        if ($this->role() === 'student') {
            return (int) $student['student_id'] === $this->userId() ? $student : null;
        }
        if ($this->role() !== 'super_admin' && (int) $student['school'] !== $this->schoolId()) {
            return null;
        }
        return $student;
    }

    protected function hasField(string $table, string $field): bool
    {
        if (!isset($this->fieldCache[$table])) {
            $this->fieldCache[$table] = $this->db->tableExists($table) ? $this->db->getFieldNames($table) : [];
        }
        return in_array($field, $this->fieldCache[$table], true);
    }

    protected function settings(): array
    {
        $rows = $this->db->table('settings')->get()->getResultArray();
        return array_column($rows, 'description', 'type');
    }

    protected function studentImageUrl(int $studentId): ?string
    {
        $file = FCPATH . 'upload/student_images/' . $studentId . '.jpg';
        if (is_file($file)) {
            return base_url('upload/student_images/' . $studentId . '.jpg?v=' . filemtime($file));
        }
        return null;
    }

    /** Enrolment (class/section) of a student for a year. */
    protected function enrolment(int $studentId, string $year): ?array
    {
        return $this->db->table('enroll e')
            ->select('e.class_id, e.section_id, e.year, c.name as class_name, sec.name as section_name')
            ->join('class c', 'c.class_id = e.class_id', 'left')
            ->join('section sec', 'sec.section_id = e.section_id', 'left')
            ->where('e.student_id', $studentId)
            ->where('e.year', $year)
            ->get()->getRowArray() ?: null;
    }

    /**
     * Attendance summary for one student over the last $days records.
     */
    protected function attendanceSummary(int $studentId, int $days = 10): array
    {
        $rows = $this->db->table('attendance')
            ->where('student_id', $studentId)
            ->orderBy('timestamp', 'DESC')
            ->limit($days)
            ->get()->getResultArray();

        $records = [];
        $present = 0;
        foreach ($rows as $row) {
            $status = (int) $row['status'];
            if (in_array($status, [1, 3], true)) {
                $present++;
            }
            $records[] = [
                'date'   => $row['timestamp'] ? date('Y-m-d', (int) $row['timestamp']) : null,
                'status' => $status,
                'notes'  => $row['notes'] ?? '',
            ];
        }
        return [
            'rate'    => count($rows) ? round($present * 100 / count($rows), 1) : null,
            'records' => array_reverse($records),
        ];
    }

    /**
     * Inserts or updates one attendance record using the same schema as the
     * web portal (school + timestamp of the day's midnight + year).
     * Status: 1 present, 2 absent, 3 late, 4 excused.
     */
    protected function writeAttendance(int $studentId, string $date, int $status, string $notes, int $schoolId, string $year, ?int $classId = null, ?int $sectionId = null): void
    {
        $timestamp = strtotime($date);
        $data = [
            'school'     => $schoolId,
            'timestamp'  => $timestamp,
            'year'       => $year,
            'student_id' => $studentId,
            'status'     => $status,
            'notes'      => $notes,
        ];
        if ($classId && $this->hasField('attendance', 'class_id')) {
            $data['class_id'] = $classId;
        }
        if ($sectionId && $this->hasField('attendance', 'section_id')) {
            $data['section_id'] = $sectionId;
        }

        $existing = $this->db->table('attendance')
            ->where('student_id', $studentId)
            ->where('timestamp', $timestamp)
            ->where('school', $schoolId)
            ->get()->getRowArray();

        if ($existing) {
            $this->db->table('attendance')->where('attendance_id', $existing['attendance_id'])->update($data);
        } else {
            $this->db->table('attendance')->insert($data);
        }
    }

    protected static function validDate(?string $date): ?string
    {
        if ($date === null || $date === '') {
            return date('Y-m-d');
        }
        $d = \DateTime::createFromFormat('Y-m-d', $date);
        return ($d && $d->format('Y-m-d') === $date) ? $date : null;
    }

    /** Arabic grade label used across the app. */
    protected static function gradeLabel(?float $percent): ?string
    {
        if ($percent === null) {
            return null;
        }
        if ($percent >= 85) return 'ممتاز';
        if ($percent >= 75) return 'جيد جداً';
        if ($percent >= 65) return 'جيد';
        if ($percent >= 50) return 'مقبول';
        return 'راسب';
    }

    /**
     * Subject results for one student: totals per subject plus the
     * component breakdown (e.g. first period / second period / final).
     */
    protected function studentResults(int $studentId, string $year, ?int $classId): array
    {
        $subjects = [];
        if ($classId) {
            $subjects = $this->db->table('subject sub')
                ->select('sub.subject_id, sub.name, sub.total_mark, sub.pass_mark, t.name as teacher_name')
                ->join('teacher t', 't.teacher_id = sub.teacher_id', 'left')
                ->where('sub.class_id', $classId)
                ->orderBy($this->hasField('subject', 'sort') ? 'sub.sort' : 'sub.name', 'ASC')
                ->get()->getResultArray();
        }

        $marks = $this->db->table('subject_marks')
            ->where('student_id', $studentId)
            ->where('year', $year)
            ->get()->getResultArray();
        $bySubject = array_column($marks, null, 'subject_id');

        $out = [];
        $sumPercent = 0.0;
        $graded = 0;
        $passed = 0;
        foreach ($subjects as $s) {
            $m = $bySubject[$s['subject_id']] ?? null;
            $obtained = $m ? (float) $m['total_obtained'] : null;
            $possible = $m ? (float) ($m['total_possible'] ?: $s['total_mark'] ?: 100) : (float) ($s['total_mark'] ?: 100);
            $percent = ($obtained !== null && $possible > 0) ? round($obtained * 100 / $possible, 1) : null;
            $passMark = (float) ($s['pass_mark'] ?: $possible / 2);
            $isPass = $obtained !== null ? $obtained >= $passMark : null;
            if ($percent !== null) {
                $sumPercent += $percent;
                $graded++;
                if ($isPass) {
                    $passed++;
                }
            }
            $components = [];
            if ($m && !empty($m['marks_json'])) {
                $decoded = json_decode($m['marks_json'], true);
                if (is_array($decoded)) {
                    foreach ($decoded as $name => $value) {
                        $components[] = ['name' => (string) $name, 'mark' => is_numeric($value) ? (float) $value : null];
                    }
                }
            }
            $out[] = [
                'subject_id'     => (int) $s['subject_id'],
                'name'           => $s['name'],
                'teacher_name'   => $s['teacher_name'],
                'total_obtained' => $obtained,
                'total_possible' => $possible,
                'pass_mark'      => $passMark,
                'percent'        => $percent,
                'passed'         => $isPass,
                'components'     => $components,
                'comment'        => $m['comment'] ?? null,
            ];
        }

        $average = $graded ? round($sumPercent / $graded, 1) : null;
        return [
            'subjects'       => $out,
            'average'        => $average,
            'grade'          => self::gradeLabel($average),
            'graded_count'   => $graded,
            'passed_count'   => $passed,
            'subjects_count' => count($out),
        ];
    }
}
