<?php

namespace App\Controllers\Api;

/**
 * Session endpoints shared by every role: who am I, logout, token refresh,
 * password change and academic years.
 */
class Session extends BaseApiController
{
    /**
     * GET /api/me
     */
    public function me()
    {
        if ($err = $this->requireAuth()) {
            return $err;
        }
        $user = $this->user();
        $school = $this->school();
        $role = $this->role();

        $data = [
            'id'          => $this->userId(),
            'role'        => $role,
            'name'        => $user['name'] ?? '',
            'username'    => $user['username'] ?? ($user['email'] ?? ($user['phone'] ?? '')),
            'email'       => $user['email'] ?? '',
            'phone'       => $user['phone'] ?? '',
            'school_id'   => $school ? (int) $school['ID'] : null,
            'school_name' => $school['name'] ?? null,
            'current_year'=> $role === 'super_admin' ? null : $this->currentYear(),
            'image_url'   => $role === 'student' ? $this->studentImageUrl($this->userId()) : null,
        ];
        if ($role === 'student') {
            $enrol = $this->enrolment($this->userId(), $this->currentYear());
            $data['class_id'] = $enrol ? (int) $enrol['class_id'] : null;
            $data['class_name'] = $enrol['class_name'] ?? null;
            $data['section_id'] = $enrol ? (int) $enrol['section_id'] : null;
            $data['section_name'] = $enrol['section_name'] ?? null;
        }

        return $this->ok([
            'user'             => $data,
            'token_expires_at' => $this->auth['exp'],
            'legacy_token'     => $this->auth['legacy'],
        ]);
    }

    /**
     * POST /api/logout
     * Revokes the token used for this request.
     */
    public function logout()
    {
        if ($err = $this->requireAuth()) {
            return $err;
        }
        if (!empty($this->auth['jti'])) {
            $this->tokens->revoke($this->auth['jti'], (int) $this->auth['exp']);
        }
        return $this->ok([], 'تم تسجيل الخروج بنجاح');
    }

    /**
     * POST /api/token/refresh
     * Exchanges a valid token (including a legacy one) for a fresh v2 token.
     */
    public function refresh()
    {
        if ($err = $this->requireAuth()) {
            return $err;
        }
        $issued = $this->tokens->issue($this->userId(), $this->role());
        if (!empty($this->auth['jti'])) {
            $this->tokens->revoke($this->auth['jti'], (int) $this->auth['exp']);
        }
        return $this->ok([
            'token'      => $issued['token'],
            'expires_at' => $issued['expires_at'],
        ]);
    }

    /**
     * POST /api/profile/password  { current_password, new_password }
     * Changing the password signs out every other device.
     */
    public function changePassword()
    {
        if ($err = $this->requireAuth()) {
            return $err;
        }
        $current = (string) $this->input('current_password', '');
        $new = (string) $this->input('new_password', '');

        if ($current === '' || $new === '') {
            return $this->fail('كلمة المرور الحالية والجديدة مطلوبتان');
        }
        if (mb_strlen($new) < 6) {
            return $this->fail('يجب أن تتكون كلمة المرور الجديدة من 6 أحرف على الأقل');
        }

        $user = $this->user();
        $stored = (string) ($user['password'] ?? '');
        $matches = password_verify($current, $stored) || ($stored !== '' && hash_equals($stored, $current));
        if (!$matches) {
            return $this->fail('كلمة المرور الحالية غير صحيحة', 401, ['code' => 'wrong_password']);
        }

        [$table, $pk] = \App\Libraries\ApiToken::USER_TABLES[$this->role()];
        $this->db->table($table)->where($pk, $this->userId())->update(['password' => password_hash($new, PASSWORD_DEFAULT)]);

        // Old tokens are now invalid (password fingerprint changed); hand back a new one.
        $issued = $this->tokens->issue($this->userId(), $this->role());

        return $this->ok([
            'token'      => $issued['token'],
            'expires_at' => $issued['expires_at'],
        ], 'تم تغيير كلمة المرور بنجاح');
    }

    /**
     * GET /api/years
     * Academic years available for the caller's school. Pass the chosen value
     * as ?year= on read endpoints to view another year.
     */
    public function years()
    {
        if ($err = $this->requireAuth(['admin', 'teacher', 'student', 'super_admin'])) {
            return $err;
        }
        $school = $this->school();
        return $this->ok([
            'current_year' => $school['year'] ?? null,
            'years'        => $this->availableYears(),
        ]);
    }
}
