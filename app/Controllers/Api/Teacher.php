<?php

namespace App\Controllers\Api;

/**
 * Teacher home: today's lessons and the classes/subjects a teacher teaches.
 * School admins can call these too with ?teacher_id= to view a teacher.
 */
class Teacher extends BaseApiController
{
    /**
     * GET /api/teacher/schedule?day=saturday..thursday|date=YYYY-MM-DD
     * Lessons for the day (defaults to today), ordered by start time.
     */
    public function schedule()
    {
        if ($err = $this->requireAuth(['teacher', 'admin'])) {
            return $err;
        }
        $teacherId = $this->teacherId();
        if (!$teacherId) {
            return $this->fail('يرجى تحديد المعلم (teacher_id)');
        }

        $day = strtolower((string) $this->input('day', ''));
        if ($day === '') {
            $date = self::validDate($this->input('date'));
            if (!$date) {
                return $this->fail('صيغة التاريخ غير صالحة (YYYY-MM-DD)');
            }
            $day = strtolower(date('l', strtotime($date)));
        }

        $rows = $this->db->table('class_routine r')
            ->select('r.class_routine_id, r.class_id, r.section_id, r.subject_id, r.time_start, r.time_start_min, r.time_end, r.time_end_min, r.am_pm, r.day, sub.name as subject_name, c.name as class_name, sec.name as section_name')
            ->join('subject sub', 'sub.subject_id = r.subject_id')
            ->join('class c', 'c.class_id = r.class_id', 'left')
            ->join('section sec', 'sec.section_id = r.section_id', 'left')
            ->where('sub.teacher_id', $teacherId)
            ->where('r.school', $this->schoolId())
            ->where('r.year', $this->currentYear())
            ->where('r.day', $day) // MySQL collation is case-insensitive
            ->get()->getResultArray();

        $lessons = array_map(function ($r) {
            $start = self::clock($r['time_start'], $r['time_start_min'], $r['am_pm'] ?? null);
            $end = self::clock($r['time_end'], $r['time_end_min'], $r['am_pm'] ?? null);
            return [
                'routine_id'     => (int) $r['class_routine_id'],
                'subject_id'     => (int) $r['subject_id'],
                'subject_name'   => $r['subject_name'],
                'class_id'       => (int) $r['class_id'],
                'class_name'     => $r['class_name'],
                'section_id'     => (int) $r['section_id'],
                'section_name'   => $r['section_name'],
                'start'          => $start,
                'end'            => $end,
                'students_count' => $this->countStudents((int) $r['class_id'], (int) $r['section_id']),
            ];
        }, $rows);
        usort($lessons, fn ($a, $b) => strcmp($a['start'], $b['start']));

        $now = date('H:i');
        $currentIndex = null;
        foreach ($lessons as $i => $l) {
            if ($l['start'] <= $now && $now < $l['end']) {
                $currentIndex = $i;
                break;
            }
        }

        return $this->ok([
            'day'           => $day,
            'current_index' => $currentIndex,
            'lessons'       => $lessons,
        ]);
    }

    /**
     * GET /api/teacher/classes
     * Every (class, section, subject) the teacher teaches, for "my classes" and
     * for pre-filling the attendance/marks pickers.
     */
    public function classes()
    {
        if ($err = $this->requireAuth(['teacher', 'admin'])) {
            return $err;
        }
        $teacherId = $this->teacherId();
        if (!$teacherId) {
            return $this->fail('يرجى تحديد المعلم (teacher_id)');
        }

        $subjects = $this->db->table('subject sub')
            ->select('sub.subject_id, sub.name as subject_name, sub.total_mark, sub.pass_mark, sub.class_id, c.name as class_name')
            ->join('class c', 'c.class_id = sub.class_id', 'left')
            ->where('sub.teacher_id', $teacherId)
            ->where('sub.school', $this->schoolId())
            ->orderBy('c.name', 'ASC')
            ->get()->getResultArray();

        $out = [];
        foreach ($subjects as $s) {
            $sections = $this->db->table('section')->where('class_id', $s['class_id'])->orderBy('name', 'ASC')->get()->getResultArray();
            $out[] = [
                'subject_id'   => (int) $s['subject_id'],
                'subject_name' => $s['subject_name'],
                'total_mark'   => (float) $s['total_mark'],
                'pass_mark'    => (float) $s['pass_mark'],
                'class_id'     => (int) $s['class_id'],
                'class_name'   => $s['class_name'],
                'sections'     => array_map(fn ($sec) => [
                    'section_id'     => (int) $sec['section_id'],
                    'name'           => $sec['name'],
                    'students_count' => $this->countStudents((int) $s['class_id'], (int) $sec['section_id']),
                ], $sections),
            ];
        }

        return $this->ok(['subjects' => $out]);
    }

    // ------------------------------------------------------------------

    private function teacherId(): int
    {
        if ($this->role() === 'teacher') {
            return $this->userId();
        }
        $id = (int) $this->input('teacher_id');
        if (!$id) {
            return 0;
        }
        $ok = $this->db->table('teacher')->where('teacher_id', $id)->where('school', $this->schoolId())->countAllResults();
        return $ok ? $id : 0;
    }

    private function countStudents(int $classId, int $sectionId): int
    {
        return $this->db->table('enroll')
            ->where(['class_id' => $classId, 'section_id' => $sectionId, 'year' => $this->currentYear(), 'school' => $this->schoolId()])
            ->countAllResults();
    }

    /** Routine rows store hour/minute (+ am/pm) separately; return 24h "HH:MM". */
    private static function clock($hour, $minute, ?string $amPm): string
    {
        $h = (int) $hour;
        $m = (int) $minute;
        if ($amPm && strtolower($amPm) === 'pm' && $h < 12) {
            $h += 12;
        }
        return sprintf('%02d:%02d', $h % 24, $m % 60);
    }
}
