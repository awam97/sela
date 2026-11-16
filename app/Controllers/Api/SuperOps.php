<?php

namespace App\Controllers\Api;

/**
 * Super-admin extras for the mobile "super admin home": platform overview,
 * quick toggles and schools that registered themselves from the website.
 */
class SuperOps extends BaseApiController
{
    /**
     * GET /api/superadmin/overview
     */
    public function overview()
    {
        if ($err = $this->requireAuth(['super_admin'])) {
            return $err;
        }
        $settings = $this->settings();
        $truthy = fn ($v) => in_array(strtolower((string) $v), ['1', 'true', 'on', 'yes'], true);

        return $this->ok([
            'stats' => [
                'schools'  => $this->db->table('schools')->countAllResults() - $this->pendingSchools()->countAllResults(),
                'cities'   => $this->db->table('cities')->countAllResults(),
                'admins'   => $this->db->table('admin')->countAllResults(),
                'teachers' => $this->db->table('teacher')->countAllResults(),
                'students' => $this->db->table('student')->countAllResults(),
            ],
            'pending_school_requests'  => $this->pendingSchools()->countAllResults(),
            'pending_student_requests' => $this->db->tableExists('registration_requests')
                ? $this->db->table('registration_requests')->where('status', 'pending')->countAllResults() : 0,
            'toggles' => [
                // Same keys accepted by POST /api/superadmin/settings/update
                'whatsapp_otp_enabled' => $truthy($settings['whatsapp_otp_enabled'] ?? 'true'),
                'maintenance_mode'     => $truthy($settings['maintenance_mode'] ?? 'false'),
            ],
        ]);
    }

    /**
     * GET /api/superadmin/school-requests
     */
    public function schoolRequests()
    {
        if ($err = $this->requireAuth(['super_admin'])) {
            return $err;
        }
        $rows = $this->pendingSchools()
            ->select('schools.ID as id, schools.name, schools.address, schools.phone, schools.email, schools.manager, cities.name as city_name')
            ->join('cities', 'cities.ID = schools.city', 'left')
            ->orderBy('schools.ID', 'DESC')
            ->get()->getResultArray();
        return $this->ok(['requests' => $rows]);
    }

    /**
     * POST /api/superadmin/school-requests/approve/(:num)
     */
    public function approveSchool($id)
    {
        return $this->decide((int) $id, true);
    }

    /**
     * POST /api/superadmin/school-requests/reject/(:num)
     */
    public function rejectSchool($id)
    {
        return $this->decide((int) $id, false);
    }

    // ------------------------------------------------------------------

    /**
     * Website sign-ups are inserted with status 'pending' (Auth::postSchoolRegistration).
     * If the column is numeric that value is stored as 0, so 0 means pending there.
     */
    private function pendingSchools()
    {
        return $this->db->table('schools')->where('schools.status', $this->statusIsNumeric() ? 0 : 'pending');
    }

    private ?bool $numericStatus = null;

    private function statusIsNumeric(): bool
    {
        if ($this->numericStatus === null) {
            $this->numericStatus = false;
            foreach ($this->db->getFieldData('schools') as $f) {
                if ($f->name === 'status') {
                    $this->numericStatus = (bool) preg_match('/int|dec|float|double|bit/i', (string) $f->type);
                }
            }
        }
        return $this->numericStatus;
    }

    private function decide(int $id, bool $approve)
    {
        if ($err = $this->requireAuth(['super_admin'])) {
            return $err;
        }
        $school = $this->pendingSchools()->where('ID', $id)->get()->getRowArray();
        if (!$school) {
            return $this->fail('الطلب غير موجود أو تمت معالجته', 404);
        }

        $status = $approve ? 1 : ($this->statusIsNumeric() ? -1 : 'rejected');
        $this->db->table('schools')->where('ID', $id)->update(['status' => $status]);

        return $this->ok([], $approve ? 'تم اعتماد المدرسة' : 'تم رفض طلب المدرسة');
    }
}
