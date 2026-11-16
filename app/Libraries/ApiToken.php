<?php

namespace App\Libraries;

use CodeIgniter\Database\BaseConnection;

/**
 * Stateless bearer tokens for the Sela mobile API.
 *
 * Access token format (v2):  v2.<base64url(json payload)>.<base64url(hmac-sha256)>
 * Payload: sub (user id), role, iat, exp, jti, fp (password fingerprint).
 *
 * - Tokens expire (api.tokenTtl seconds, default 30 days).
 * - Changing a user's password invalidates every token issued before (fp check).
 * - POST /api/logout revokes a single token by jti.
 * - The signing secret comes from .env (api.tokenSecret, else encryption.key).
 *
 * Legacy tokens ("<id>:<role>:<hmac>", never expiring) are only accepted while
 * api.legacyCompat is true, so already-installed app builds keep working during
 * the transition. Turn it off once every user is on a build that re-logs in.
 */
class ApiToken
{
    public const ROLES = ['super_admin', 'admin', 'teacher', 'student'];

    /** role => [table, primary key] */
    public const USER_TABLES = [
        'super_admin' => ['super', 'super_id'],
        'admin'       => ['admin', 'admin_id'],
        'teacher'     => ['teacher', 'teacher_id'],
        'student'     => ['student', 'student_id'],
    ];

    private const LEGACY_SECRET = 'sela_secure_api_key_2026';

    private BaseConnection $db;

    public function __construct(?BaseConnection $db = null)
    {
        $this->db = $db ?? \Config\Database::connect();
    }

    // ------------------------------------------------------------------
    // Configuration
    // ------------------------------------------------------------------

    public static function secret(): string
    {
        $secret = (string) (env('api.tokenSecret') ?: env('encryption.key') ?: '');
        if ($secret === '') {
            log_message('critical', 'api.tokenSecret is not set in .env; falling back to the built-in key. Set a long random api.tokenSecret in production.');
            return self::LEGACY_SECRET;
        }
        return $secret;
    }

    public static function ttl(): int
    {
        $ttl = (int) (env('api.tokenTtl') ?: 0);
        return $ttl > 0 ? $ttl : 60 * 60 * 24 * 30;
    }

    public static function legacyCompat(): bool
    {
        $value = env('api.legacyCompat');
        if ($value === null || $value === '') {
            return true; // keep old app builds working until explicitly turned off
        }
        return in_array(strtolower((string) $value), ['1', 'true', 'on', 'yes'], true);
    }

    // ------------------------------------------------------------------
    // Access tokens
    // ------------------------------------------------------------------

    /**
     * @return array{token: string, expires_at: int}
     */
    public function issue(int $userId, string $role): array
    {
        $now = time();
        $payload = [
            'sub'  => $userId,
            'role' => $role,
            'iat'  => $now,
            'exp'  => $now + self::ttl(),
            'jti'  => bin2hex(random_bytes(12)),
            'fp'   => $this->fingerprint($this->loadUser($role, $userId)),
        ];
        $body = 'v2.' . self::b64url(json_encode($payload));
        return [
            'token'      => $body . '.' . self::b64url(hash_hmac('sha256', $body, self::secret(), true)),
            'expires_at' => $payload['exp'],
        ];
    }

    /**
     * Validates an access token and returns the session, or null.
     *
     * @return array{user_id:int, role:string, jti:?string, exp:?int, legacy:bool, user:array}|null
     */
    public function verify(string $token): ?array
    {
        $token = trim($token);
        if ($token === '') {
            return null;
        }

        if (str_starts_with($token, 'v2.')) {
            $parts = explode('.', $token);
            if (count($parts) !== 3) {
                return null;
            }
            $body = $parts[0] . '.' . $parts[1];
            $expected = self::b64url(hash_hmac('sha256', $body, self::secret(), true));
            if (!hash_equals($expected, $parts[2])) {
                return null;
            }
            $payload = json_decode(self::b64urlDecode($parts[1]), true);
            if (!is_array($payload) || !isset($payload['sub'], $payload['role'], $payload['exp'], $payload['jti'])) {
                return null;
            }
            if (!in_array($payload['role'], self::ROLES, true) || time() >= (int) $payload['exp']) {
                return null;
            }
            if ($this->isRevoked((string) $payload['jti'])) {
                return null;
            }
            $user = $this->loadUser($payload['role'], (int) $payload['sub']);
            if (!$user || !hash_equals($this->fingerprint($user), (string) ($payload['fp'] ?? ''))) {
                return null;
            }
            return [
                'user_id' => (int) $payload['sub'],
                'role'    => $payload['role'],
                'jti'     => (string) $payload['jti'],
                'exp'     => (int) $payload['exp'],
                'legacy'  => false,
                'user'    => $user,
            ];
        }

        // Legacy format: "<id>:<role>:<hex hmac>"
        if (!self::legacyCompat()) {
            return null;
        }
        $parts = explode(':', $token);
        if (count($parts) !== 3) {
            return null;
        }
        [$userId, $role, $signature] = $parts;
        if (!in_array($role, self::ROLES, true) || !ctype_digit($userId)) {
            return null;
        }
        $expected = hash_hmac('sha256', $userId . ':' . $role, self::LEGACY_SECRET);
        if (!hash_equals($expected, $signature)) {
            return null;
        }
        $user = $this->loadUser($role, (int) $userId);
        if (!$user) {
            return null;
        }
        return [
            'user_id' => (int) $userId,
            'role'    => $role,
            'jti'     => null,
            'exp'     => null,
            'legacy'  => true,
            'user'    => $user,
        ];
    }

    public function revoke(string $jti, int $expiresAt): void
    {
        if ($this->db->tableExists('api_token_revocations')) {
            $this->db->table('api_token_revocations')->ignore(true)->insert([
                'jti'        => $jti,
                'expires_at' => date('Y-m-d H:i:s', $expiresAt),
                'created_at' => date('Y-m-d H:i:s'),
            ]);
            // Opportunistic cleanup of rows that can no longer matter.
            if (random_int(1, 50) === 1) {
                $this->db->table('api_token_revocations')->where('expires_at <', date('Y-m-d H:i:s'))->delete();
            }
            return;
        }
        cache()->save('api_revoked_' . $jti, 1, max(60, $expiresAt - time()));
    }

    private function isRevoked(string $jti): bool
    {
        if ($this->db->tableExists('api_token_revocations')) {
            return $this->db->table('api_token_revocations')->where('jti', $jti)->countAllResults() > 0;
        }
        return (bool) cache()->get('api_revoked_' . $jti);
    }

    // ------------------------------------------------------------------
    // Short-lived signed payloads (login step tokens, OTP tokens, print links)
    // ------------------------------------------------------------------

    public static function signPayload(array $payload): string
    {
        $body = self::b64url(json_encode($payload));
        return $body . '.' . self::b64url(hash_hmac('sha256', 'p.' . $body, self::secret(), true));
    }

    /**
     * Returns the payload if the signature is valid and `exp` has not passed.
     */
    public static function readPayload(string $token): ?array
    {
        $parts = explode('.', trim($token));
        if (count($parts) !== 2) {
            return null;
        }
        $expected = self::b64url(hash_hmac('sha256', 'p.' . $parts[0], self::secret(), true));
        if (!hash_equals($expected, $parts[1])) {
            return null;
        }
        $payload = json_decode(self::b64urlDecode($parts[0]), true);
        if (!is_array($payload) || !isset($payload['exp']) || time() >= (int) $payload['exp']) {
            return null;
        }
        return $payload;
    }

    public static function hashOtp(string $otp, string $nonce): string
    {
        return hash_hmac('sha256', 'otp.' . $nonce . '.' . $otp, self::secret());
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    public function loadUser(string $role, int $userId): ?array
    {
        if (!isset(self::USER_TABLES[$role])) {
            return null;
        }
        [$table, $pk] = self::USER_TABLES[$role];
        $row = $this->db->table($table)->where($pk, $userId)->get()->getRowArray();
        return $row ?: null;
    }

    private function fingerprint(?array $user): string
    {
        return substr(hash_hmac('sha256', 'fp.' . (string) ($user['password'] ?? ''), self::secret()), 0, 16);
    }

    public static function b64url(string $raw): string
    {
        return rtrim(strtr(base64_encode($raw), '+/', '-_'), '=');
    }

    public static function b64urlDecode(string $data): string
    {
        $pad = strlen($data) % 4;
        if ($pad) {
            $data .= str_repeat('=', 4 - $pad);
        }
        return (string) base64_decode(strtr($data, '-_', '+/'), true);
    }
}
