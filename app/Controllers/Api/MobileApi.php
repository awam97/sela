<?php

namespace App\Controllers\Api;

use CodeIgniter\HTTP\RequestInterface;
use CodeIgniter\HTTP\ResponseInterface;
use Psr\Log\LoggerInterface;

class MobileApi extends BaseApiController
{
    public function initController(RequestInterface $request, ResponseInterface $response, LoggerInterface $logger)
    {
        parent::initController($request, $response, $logger);

        // Handle preflight OPTIONS requests immediately
        if (strtolower($this->request->getMethod()) === 'options') {
            die();
        }
    }

    /**
     * Validates the bearer token (see App\Libraries\ApiToken) and, when $roles is
     * given, that the caller has one of those roles. Returns the session array
     * ['user_id', 'role', ...] or false.
     */
    private function authenticateToken(?array $roles = null)
    {
        $session = $this->tokens->verify($this->bearerToken());
        if (!$session || ($roles !== null && !in_array($session['role'], $roles, true))) {
            return false;
        }
        $this->auth = $session;
        return $session;
    }

    private function issueToken(int $userId, string $role): string
    {
        return $this->tokens->issue($userId, $role)['token'];
    }

    /**
     * API Status Ping
     * GET /api
     */
    public function index()
    {
        return $this->response->setJSON([
            'status' => 'online',
            'system' => 'منصة صلة (Sela Platform)',
            'version' => '1.0.0',
            'api_status' => 'Active & Secure',
            'message' => 'مرحباً بك في واجهة برمجة تطبيقات منصة صلة'
        ]);
    }

    /**
     * Fetch custom mobile app view titles with robust defaults
     */
    private function getAppTitles()
    {
        $settingsRows = $this->db->table('settings')->get()->getResultArray();
        $settings = [];
        foreach ($settingsRows as $row) {
            $settings[$row['type']] = $row['description'];
        }

        return [
            'menu_admin_students' => !empty(trim($settings['menu_admin_students'] ?? '')) ? $settings['menu_admin_students'] : 'دليل وشؤون الطلاب',
            'menu_admin_attendance' => !empty(trim($settings['menu_admin_attendance'] ?? '')) ? $settings['menu_admin_attendance'] : 'تسجيل الحضور والغياب',
            'menu_admin_registrations' => !empty(trim($settings['menu_admin_registrations'] ?? '')) ? $settings['menu_admin_registrations'] : 'طلبات الالتحاق الجديدة',
            'menu_admin_finance' => !empty(trim($settings['menu_admin_finance'] ?? '')) ? $settings['menu_admin_finance'] : 'الإدارة المالية والفواتير',
            'menu_admin_settings' => !empty(trim($settings['menu_admin_settings'] ?? '')) ? $settings['menu_admin_settings'] : 'الملف الشخصي للمسؤول',
            'menu_mobile_subjects' => !empty(trim($settings['menu_mobile_subjects'] ?? '')) ? $settings['menu_mobile_subjects'] : 'دليل المناهج والمواد',
            'menu_mobile_marks' => !empty(trim($settings['menu_mobile_marks'] ?? '')) ? $settings['menu_mobile_marks'] : 'رصد درجات المواد',
            'menu_mobile_student_affairs' => !empty(trim($settings['menu_mobile_student_affairs'] ?? '')) ? $settings['menu_mobile_student_affairs'] : 'شؤون الطلبة والقبول',
            'menu_mobile_qr_scanner' => !empty(trim($settings['menu_mobile_qr_scanner'] ?? '')) ? $settings['menu_mobile_qr_scanner'] : 'مسح معرف الطالب (QR)',
            'menu_mobile_student_photos' => !empty(trim($settings['menu_mobile_student_photos'] ?? '')) ? $settings['menu_mobile_student_photos'] : 'إدارة صور الطلاب',
            'menu_mobile_students_desc' => !empty(trim($settings['menu_mobile_students_desc'] ?? '')) ? $settings['menu_mobile_students_desc'] : 'البحث عن الطلاب والتحكم ببياناتهم وسجلاتهم.',
            'menu_mobile_qr_scanner_desc' => !empty(trim($settings['menu_mobile_qr_scanner_desc'] ?? '')) ? $settings['menu_mobile_qr_scanner_desc'] : 'امسح الرمز المربوط بالهوية للتحقق الفوري.',
            'menu_mobile_attendance_desc' => !empty(trim($settings['menu_mobile_attendance_desc'] ?? '')) ? $settings['menu_mobile_attendance_desc'] : 'رصد الحضور والغياب اليومي للطلاب بالفصول.',
            'menu_mobile_marks_desc' => !empty(trim($settings['menu_mobile_marks_desc'] ?? '')) ? $settings['menu_mobile_marks_desc'] : 'إدخال وتحديث درجات الطلاب في الاختبارات والأنشطة.',
            'menu_mobile_student_photos_desc' => !empty(trim($settings['menu_mobile_student_photos_desc'] ?? '')) ? $settings['menu_mobile_student_photos_desc'] : 'التقاط وتحديث الصور الشخصية للطلاب عبر الكاميرا.',
            'menu_mobile_registrations_desc' => !empty(trim($settings['menu_mobile_registrations_desc'] ?? '')) ? $settings['menu_mobile_registrations_desc'] : 'مراجعة واعتماد ملفات تسجيل الطلاب المنضمين حديثاً.',
            'login_welcome_title' => !empty(trim($settings['login_welcome_title'] ?? '')) ? $settings['login_welcome_title'] : 'مرحباً بك في منصة صلة',
            'login_welcome_subtitle' => !empty(trim($settings['login_welcome_subtitle'] ?? '')) ? $settings['login_welcome_subtitle'] : 'الرجاء تسجيل الدخول لمتابعة حسابك التعليمي',
            'login_btn_text' => !empty(trim($settings['login_btn_text'] ?? '')) ? $settings['login_btn_text'] : 'تسجيل الدخول',
            'login_username_hint' => !empty(trim($settings['login_username_hint'] ?? '')) ? $settings['login_username_hint'] : 'اسم المستخدم أو رقم الهاتف',
            'login_password_hint' => !empty(trim($settings['login_password_hint'] ?? '')) ? $settings['login_password_hint'] : 'كلمة المرور',
            'dash_welcome_admin' => !empty(trim($settings['dash_welcome_admin'] ?? '')) ? $settings['dash_welcome_admin'] : 'أهلاً بك مجدداً في إدارة المدرسة',
            'dash_welcome_teacher' => !empty(trim($settings['dash_welcome_teacher'] ?? '')) ? $settings['dash_welcome_teacher'] : 'معلمنا الفاضل، أهلاً بك في البوابة',
            'dash_section_title' => !empty(trim($settings['dash_section_title'] ?? '')) ? $settings['dash_section_title'] : 'لوحة التحكم والإدارة',
            'lbl_save_attendance' => !empty(trim($settings['lbl_save_attendance'] ?? '')) ? $settings['lbl_save_attendance'] : 'حفظ الحضور والغياب',
            'lbl_select_class' => !empty(trim($settings['lbl_select_class'] ?? '')) ? $settings['lbl_select_class'] : 'اختر الفصل الدراسي',
            'lbl_present' => !empty(trim($settings['lbl_present'] ?? '')) ? $settings['lbl_present'] : 'حاضر',
            'lbl_absent' => !empty(trim($settings['lbl_absent'] ?? '')) ? $settings['lbl_absent'] : 'غائب',
            'lbl_late' => !empty(trim($settings['lbl_late'] ?? '')) ? $settings['lbl_late'] : 'تأخر',
            'lbl_excused' => !empty(trim($settings['lbl_excused'] ?? '')) ? $settings['lbl_excused'] : 'إجازة',
            'lbl_total_paid' => !empty(trim($settings['lbl_total_paid'] ?? '')) ? $settings['lbl_total_paid'] : 'إجمالي المدفوعات',
            'lbl_remaining_balance' => !empty(trim($settings['lbl_remaining_balance'] ?? '')) ? $settings['lbl_remaining_balance'] : 'المستحقات المتبقية',
            'lbl_invoices' => !empty(trim($settings['lbl_invoices'] ?? '')) ? $settings['lbl_invoices'] : 'الفواتير',
            'lbl_logout' => !empty(trim($settings['lbl_logout'] ?? '')) ? $settings['lbl_logout'] : 'تسجيل الخروج',
            'lbl_change_password' => !empty(trim($settings['lbl_change_password'] ?? '')) ? $settings['lbl_change_password'] : 'تغيير كلمة المرور',
            'lbl_qr_instruction' => !empty(trim($settings['lbl_qr_instruction'] ?? '')) ? $settings['lbl_qr_instruction'] : 'وجه الكاميرا نحو الرمز للتحقق الفوري',
            'lbl_search_student' => !empty(trim($settings['lbl_search_student'] ?? '')) ? $settings['lbl_search_student'] : 'بحث باسم الطالب أو رقم القيد...',
            'lbl_save_marks' => !empty(trim($settings['lbl_save_marks'] ?? '')) ? $settings['lbl_save_marks'] : 'حفظ ورصد الدرجات',
            'lbl_select_exam_category' => !empty(trim($settings['lbl_select_exam_category'] ?? '')) ? $settings['lbl_select_exam_category'] : 'اختر فئة التقييم (أعمال سنة / امتحانات)',
            'lbl_success_save' => !empty(trim($settings['lbl_success_save'] ?? '')) ? $settings['lbl_success_save'] : 'تم حفظ البيانات بنجاح',
        ];
    }

    /**
     * Authentication Endpoint
     * POST /api/login
     */
    public function login()
    {
        // Bulletproof native PHP parsing: Support both raw JSON payloads and standard POST parameters without framework exception risks
        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }

        $username = $json['username'] ?? $this->request->getPost('username') ?? $_REQUEST['username'] ?? '';
        $password = $json['password'] ?? $this->request->getPost('password') ?? $_REQUEST['password'] ?? '';

        if (empty($username) || empty($password)) {
            return $this->response->setJSON([
                'status' => 'error',
                'message' => 'اسم المستخدم وكلمة المرور مطلوبان'
            ])->setStatusCode(400);
        }

        // Fetch system settings to check if OTP is enabled globally
        $settingsRows = $this->db->table('settings')->get()->getResultArray();
        $settings = [];
        foreach ($settingsRows as $row) {
            $settings[$row['type']] = $row['description'];
        }
        $waSetting = strtolower($settings['whatsapp_otp_enabled'] ?? 'true');
        $waEnabled = in_array($waSetting, ['true', '1', 'on', 'yes']);

        // 1. Check Super Admin Table
        $super = $this->db->table('super')->where('username', $username)->get()->getRowArray();
        if ($super) {
            $authenticated = false;
            $needUpgrade = false;

            if (password_verify($password, $super['password'])) {
                $authenticated = true;
            } elseif ($password === $super['password']) {
                $authenticated = true;
                $needUpgrade = true;
            }

            if ($authenticated) {
                if ($needUpgrade) {
                    $newHash = password_hash($password, PASSWORD_DEFAULT);
                    $this->db->table('super')->where('super_id', $super['super_id'])->update(['password' => $newHash]);
                }

                // If OTP is enabled globally, start dynamic verification flow
                if ($waEnabled) {
                    $phone = $super['phone'] ?? '';
                    $email = $super['email'] ?? '';
                    
                    $maskedPhone = empty($phone) ? '' : substr($phone, 0, 4) . '****' . substr($phone, -4);
                    $maskedEmail = empty($email) ? '' : substr($email, 0, 3) . '****' . substr($email, strpos($email, '@') - 2);

                    // Generate secure transient token (valid for 5 minutes)
                    $tempToken = \App\Libraries\ApiToken::signPayload([
                        'user_id' => (int)$super['super_id'],
                        'role' => 'super_admin',
                        'k' => 'login',
                        'exp' => time() + 300
                    ]);

                    return $this->response->setJSON([
                        'status' => 'otp_required',
                        'temp_token' => $tempToken,
                        'phone' => $maskedPhone,
                        'email' => $maskedEmail,
                        'wa_enabled' => true
                    ]);
                }

                $token = $this->issueToken((int)$super['super_id'], 'super_admin');

                return $this->response->setJSON([
                    'status' => 'success',
                    'token' => $token,
                    'user' => [
                        'id' => (int)$super['super_id'],
                        'username' => $super['username'],
                        'role' => 'super_admin',
                        'name' => $super['name'] ?? 'المدير العام للمنصة',
                        'school_id' => null,
                        'school_name' => null
                    ]
                ]);
            }
        }

        // 2. Check Standard Admin Table
        $admin = $this->db->table('admin')->where('username', $username)->get()->getRowArray();
        if ($admin) {
            $authenticated = false;
            $needUpgrade = false;

            if (password_verify($password, $admin['password'])) {
                $authenticated = true;
            } elseif ($password === $admin['password']) {
                $authenticated = true;
                $needUpgrade = true;
            }

            if ($authenticated) {
                if ($needUpgrade) {
                    $newHash = password_hash($password, PASSWORD_DEFAULT);
                    $this->db->table('admin')->where('admin_id', $admin['admin_id'])->update(['password' => $newHash]);
                }

                // If OTP is enabled globally, start dynamic verification flow
                if ($waEnabled) {
                    $phone = $admin['phone'] ?? '';
                    $email = $admin['email'] ?? '';
                    
                    $maskedPhone = empty($phone) ? '' : substr($phone, 0, 4) . '****' . substr($phone, -4);
                    $maskedEmail = empty($email) ? '' : substr($email, 0, 3) . '****' . substr($email, strpos($email, '@') - 2);

                    // Generate secure transient token (valid for 5 minutes)
                    $tempToken = \App\Libraries\ApiToken::signPayload([
                        'user_id' => (int)$admin['admin_id'],
                        'role' => 'admin',
                        'k' => 'login',
                        'exp' => time() + 300
                    ]);

                    return $this->response->setJSON([
                        'status' => 'otp_required',
                        'temp_token' => $tempToken,
                        'phone' => $maskedPhone,
                        'email' => $maskedEmail,
                        'wa_enabled' => true
                    ]);
                }

                $token = $this->issueToken((int)$admin['admin_id'], 'admin');
                
                // Get school details
                $school = $this->db->table('schools')->where('ID', $admin['school'])->get()->getRowArray();

                return $this->response->setJSON([
                    'status' => 'success',
                    'token' => $token,
                    'user' => [
                        'id' => (int)$admin['admin_id'],
                        'username' => $admin['username'],
                        'role' => 'admin',
                        'name' => $admin['name'] ?? 'مدير المدرسة',
                        'school_id' => (int)$admin['school'],
                        'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                    ]
                ]);
            }
        }

        // 3. Check Teacher Table (dynamically schema-aware to prevent missing column exceptions)
        $teacherFields = $this->db->getFieldNames('teacher');
        $hasEmail = in_array('email', $teacherFields);
        $hasPhone = in_array('phone', $teacherFields);

        $teacher = null;
        if ($hasEmail || $hasPhone) {
            $teacherBuilder = $this->db->table('teacher')->groupStart();
            if ($hasEmail) {
                $teacherBuilder->where('email', $username);
            }
            if ($hasPhone) {
                if ($hasEmail) {
                    $teacherBuilder->orWhere('phone', $username);
                } else {
                    $teacherBuilder->where('phone', $username);
                }
            }
            $teacher = $teacherBuilder->groupEnd()->get()->getRowArray();
        }

        if ($teacher) {
            $authenticated = false;
            $needUpgrade = false;

            if (password_verify($password, $teacher['password'])) {
                $authenticated = true;
            } elseif ($password === $teacher['password']) {
                $authenticated = true;
                $needUpgrade = true;
            }

            if ($authenticated) {
                if ($needUpgrade) {
                    $newHash = password_hash($password, PASSWORD_DEFAULT);
                    $this->db->table('teacher')->where('teacher_id', $teacher['teacher_id'])->update(['password' => $newHash]);
                }

                // If OTP is enabled globally, start dynamic verification flow
                if ($waEnabled) {
                    $phone = $teacher['phone'] ?? '';
                    $email = $teacher['email'] ?? '';
                    
                    $maskedPhone = empty($phone) ? '' : substr($phone, 0, 4) . '****' . substr($phone, -4);
                    $maskedEmail = empty($email) ? '' : substr($email, 0, 3) . '****' . substr($email, strpos($email, '@') - 2);

                    // Generate secure transient token (valid for 5 minutes)
                    $tempToken = \App\Libraries\ApiToken::signPayload([
                        'user_id' => (int)$teacher['teacher_id'],
                        'role' => 'teacher',
                        'k' => 'login',
                        'exp' => time() + 300
                    ]);

                    return $this->response->setJSON([
                        'status' => 'otp_required',
                        'temp_token' => $tempToken,
                        'phone' => $maskedPhone,
                        'email' => $maskedEmail,
                        'wa_enabled' => true
                    ]);
                }

                $token = $this->issueToken((int)$teacher['teacher_id'], 'teacher');
                
                // Get school details
                $school = $this->db->table('schools')->where('ID', $teacher['school'])->get()->getRowArray();

                return $this->response->setJSON([
                    'status' => 'success',
                    'token' => $token,
                    'user' => [
                        'id' => (int)$teacher['teacher_id'],
                        'username' => $teacher['email'] ?? $teacher['phone'],
                        'role' => 'teacher',
                        'name' => $teacher['name'] ?? 'معلم',
                        'school_id' => (int)$teacher['school'],
                        'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                    ]
                ]);
            }
        }

        // 4. Check Student Table
        $student = $this->db->table('student')->where('username', $username)->get()->getRowArray();
        if ($student) {
            $authenticated = false;
            $needUpgrade = false;

            if (password_verify($password, $student['password'])) {
                $authenticated = true;
            } elseif ($password === $student['password']) {
                $authenticated = true;
                $needUpgrade = true;
            }

            if ($authenticated) {
                if ($needUpgrade) {
                    $newHash = password_hash($password, PASSWORD_DEFAULT);
                    $this->db->table('student')->where('student_id', $student['student_id'])->update(['password' => $newHash]);
                }

                // Students bypass OTP for seamless access to Sela Mobile App
                $token = $this->issueToken((int)$student['student_id'], 'student');
                
                // Get school details
                $school = $this->db->table('schools')->where('ID', $student['school'])->get()->getRowArray();

                return $this->response->setJSON([
                    'status' => 'success',
                    'token' => $token,
                    'user' => [
                        'id' => (int)$student['student_id'],
                        'username' => $student['username'],
                        'role' => 'student',
                        'name' => $student['name'] ?? 'طالب',
                        'school_id' => (int)$student['school'],
                        'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                    ]
                ]);
            }
        }

        return $this->response->setJSON([
            'status' => 'error',
            'message' => 'بيانات الدخول غير صحيحة'
        ])->setStatusCode(401);
    }

    /**
     * Dispatch OTP Code
     * POST /api/send-otp
     */
    public function sendOtp()
    {
        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }
        $tempToken = $json['temp_token'] ?? $this->request->getPost('temp_token') ?? $_REQUEST['temp_token'] ?? '';
        $method = $json['method'] ?? $this->request->getPost('method') ?? $_REQUEST['method'] ?? 'whatsapp'; // 'whatsapp' or 'email'

        if (empty($tempToken)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'رمز المعاملة الموقت مفقود'])->setStatusCode(400);
        }

        // Validate temporary login token (signed, expires after 5 minutes)
        $tempData = \App\Libraries\ApiToken::readPayload((string) $tempToken);
        if (!$tempData || ($tempData['k'] ?? '') !== 'login') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'انتهت صلاحية جلسة تسجيل الدخول المؤقتة أو الرمز غير صالح'])->setStatusCode(400);
        }

        // Basic resend throttle: at most one code every 45 seconds per login attempt
        $throttleKey = 'api_otp_send_' . md5($tempToken);
        if (cache()->get($throttleKey)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'يرجى الانتظار قليلاً قبل طلب رمز جديد'])->setStatusCode(429);
        }

        $userId = $tempData['user_id'];
        $role = $tempData['role'];

        // Get user details
        if ($role === 'super_admin') {
            $user = $this->db->table('super')->where('super_id', $userId)->get()->getRowArray();
        } elseif ($role === 'teacher') {
            $user = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
        } elseif ($role === 'student') {
            $user = $this->db->table('student')->where('student_id', $userId)->get()->getRowArray();
        } else {
            $user = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
        }

        if (!$user) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
        }

        // Generate 6-digit random OTP
        $otp = (string) random_int(100000, 999999);

        // Send OTP via chosen channel
        if ($method === 'whatsapp') {
            $phone = $user['phone'] ?? '';
            if (empty($phone)) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'رقم الهاتف الخاص بك غير مسجل بالنظام'])->setStatusCode(400);
            }
            $this->sendOtpWhatsApp($phone, $otp);
        } else {
            $email = $user['email'] ?? '';
            if (empty($email)) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'بريدك الإلكتروني غير مسجل بالنظام'])->setStatusCode(400);
            }
            if (!$this->sendOtpEmail($email, $otp)) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'فشل إرسال البريد الإلكتروني. يرجى مراجعة إعدادات SMTP.'])->setStatusCode(500);
            }
        }

        // Generate secure Dynamic OTP Verification Token (valid for 10 minutes)
        // The code itself is never put in the token, only a keyed hash of it.
        $nonce = bin2hex(random_bytes(12));
        $verifyToken = \App\Libraries\ApiToken::signPayload([
            'k' => 'otp',
            'user_id' => $userId,
            'role' => $role,
            'n' => $nonce,
            'h' => \App\Libraries\ApiToken::hashOtp($otp, $nonce),
            'exp' => time() + 600
        ]);
        cache()->save($throttleKey, 1, 45);

        return $this->response->setJSON([
            'status' => 'success',
            'otp_token' => $verifyToken,
            'message' => 'تم إرسال رمز التحقق بنجاح!'
        ]);
    }

    /**
     * Verify OTP and Login
     * POST /api/verify-otp
     */
    public function verifyOtp()
    {
        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }
        $otpToken = $json['otp_token'] ?? $this->request->getPost('otp_token') ?? $_REQUEST['otp_token'] ?? '';
        $code = $json['code'] ?? $this->request->getPost('code') ?? $_REQUEST['code'] ?? '';

        if (empty($otpToken) || empty($code)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الرمز والتوكن مطلوبان'])->setStatusCode(400);
        }

        // Validate OTP verification token (signed, expires after 10 minutes)
        $verifyData = \App\Libraries\ApiToken::readPayload((string) $otpToken);
        if (!$verifyData || ($verifyData['k'] ?? '') !== 'otp') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'انتهت صلاحية رمز التحقق (10 دقائق) أو الرمز غير صالح'])->setStatusCode(400);
        }

        // At most 5 wrong guesses per code; the code is single-use.
        $attemptKey = 'api_otp_try_' . $verifyData['n'];
        $attempts = (int) cache()->get($attemptKey);
        if ($attempts >= 5 || cache()->get('api_otp_used_' . $verifyData['n'])) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'تم تجاوز عدد المحاولات. يرجى طلب رمز جديد'])->setStatusCode(429);
        }
        if (!hash_equals((string) $verifyData['h'], \App\Libraries\ApiToken::hashOtp(trim((string) $code), (string) $verifyData['n']))) {
            cache()->save($attemptKey, $attempts + 1, 600);
            return $this->response->setJSON(['status' => 'error', 'message' => 'رمز التحقق غير صحيح'])->setStatusCode(401);
        }
        cache()->save('api_otp_used_' . $verifyData['n'], 1, 600);

        $userId = $verifyData['user_id'];
        $role = $verifyData['role'];

        // Get user profile details
        if ($role === 'super_admin') {
            $super = $this->db->table('super')->where('super_id', $userId)->get()->getRowArray();
            if (!$super) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }

            $token = $this->issueToken((int)$super['super_id'], 'super_admin');
            return $this->response->setJSON([
                'status' => 'success',
                'token' => $token,
                'user' => [
                    'id' => (int)$super['super_id'],
                    'username' => $super['username'],
                    'role' => 'super_admin',
                    'name' => 'المدير العام للمنصة',
                    'school_id' => null
                ]
            ]);
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            if (!$teacher) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }

            $token = $this->issueToken((int)$teacher['teacher_id'], 'teacher');
            
            // Get school details
            $school = $this->db->table('schools')->where('ID', $teacher['school'])->get()->getRowArray();

            return $this->response->setJSON([
                'status' => 'success',
                'token' => $token,
                'user' => [
                    'id' => (int)$teacher['teacher_id'],
                    'username' => $teacher['email'] ?? $teacher['phone'],
                    'role' => 'teacher',
                    'name' => $teacher['name'] ?? 'معلم',
                    'school_id' => (int)$teacher['school'],
                    'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                ]
            ]);
        } elseif ($role === 'student') {
            $student = $this->db->table('student')->where('student_id', $userId)->get()->getRowArray();
            if (!$student) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }

            $token = $this->issueToken((int)$student['student_id'], 'student');
            
            // Get school details
            $school = $this->db->table('schools')->where('ID', $student['school'])->get()->getRowArray();

            return $this->response->setJSON([
                'status' => 'success',
                'token' => $token,
                'user' => [
                    'id' => (int)$student['student_id'],
                    'username' => $student['username'],
                    'role' => 'student',
                    'name' => $student['name'] ?? 'طالب',
                    'school_id' => (int)$student['school'],
                    'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                ]
            ]);
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            if (!$admin) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }

            $token = $this->issueToken((int)$admin['admin_id'], 'admin');
            
            // Get school details
            $school = $this->db->table('schools')->where('ID', $admin['school'])->get()->getRowArray();

            return $this->response->setJSON([
                'status' => 'success',
                'token' => $token,
                'user' => [
                    'id' => (int)$admin['admin_id'],
                    'username' => $admin['username'],
                    'role' => 'admin',
                    'name' => $admin['name'] ?? 'مدير المدرسة',
                    'school_id' => (int)$admin['school'],
                    'school_name' => $school ? $school['name'] : 'مدرسة السيلا'
                ]
            ]);
        }
    }

    /**
     * Send OTP via WhatsApp
     */
    private function sendOtpWhatsApp($phone, $otp)
    {
        $apiKey = $this->db->table('settings')->where('type', 'textmebot_api_key')->get()->getRow()->description ?? '';
        $system_name = $this->db->table('settings')->where('type', 'system_name')->get()->getRow()->description ?? 'منصة صلة';

        if (empty($apiKey)) return;

        $text = urlencode("*{$system_name}*\n\nرمز التحقق الخاص بك للدخول هو: *{$otp}*\n\nهذا الرمز صالح لمدة 10 دقائق فقط. يرجى عدم مشاركته مع أحد.");
        $recipient = urlencode($phone);
        $url = "https://api.textmebot.com/send.php?recipient={$recipient}&apikey={$apiKey}&text={$text}";

        $ch = curl_init();
        curl_setopt($ch, CURLOPT_URL, $url);
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
        curl_exec($ch);
        curl_close($ch);
    }

    /**
     * Send OTP via Email
     */
    private function sendOtpEmail($to, $otp)
    {
        $settings = $this->db->table('settings')->get()->getResultArray();
        $config = [];
        foreach ($settings as $row) {
            $config[$row['type']] = $row['description'];
        }

        $email = \Config\Services::email();

        $smtp_port = (int)($config['smtp_port'] ?? 587);
        $smtp_crypto = $config['smtp_crypto'] ?? 'tls';

        if ($smtp_port === 587 && strtolower($smtp_crypto) === 'ssl') {
            $smtp_crypto = 'tls';
        } elseif ($smtp_port === 465 && strtolower($smtp_crypto) === 'tls') {
            $smtp_crypto = 'ssl';
        }

        $smtp_config = [
            'protocol' => 'smtp',
            'SMTPHost' => $config['smtp_host'] ?? '',
            'SMTPUser' => $config['smtp_user'] ?? '',
            'SMTPPass' => $config['smtp_pass'] ?? '',
            'SMTPPort' => $smtp_port,
            'SMTPCrypto' => $smtp_crypto,
            'mailType' => 'html',
            'charset'  => 'utf-8',
            'newline'  => "\r\n",
            'CRLF'     => "\r\n"
        ];

        $email->initialize($smtp_config);
        $email->setFrom($config['mail_from'] ?? 'no-reply@sela.ly', $config['system_name'] ?? 'Sela Platform');
        $email->setTo($to);
        $email->setSubject('رمز التحقق للدخول - ' . ($config['system_name'] ?? 'صلة'));
        
        $message = "
            <!DOCTYPE html>
            <html lang='ar' dir='rtl'>
            <head>
                <meta charset='UTF-8'>
                <style>
                    body { background-color: #f4f7f9; margin: 0; padding: 0; font-family: Arial, sans-serif; }
                    .email-wrapper { width: 100%; padding: 40px 0; background-color: #f4f7f9; }
                    .email-card { max-width: 500px; margin: 0 auto; background: #ffffff; border-radius: 20px; overflow: hidden; box-shadow: 0 10px 30px rgba(0,0,0,0.05); }
                    .header { background: #192A56; padding: 40px 20px; text-align: center; }
                    .body { padding: 40px; text-align: center; }
                    .title { font-size: 24px; font-weight: 800; color: #192A56; margin-bottom: 10px; }
                    .subtitle { font-size: 16px; color: #64748b; line-height: 1.6; margin-bottom: 30px; }
                    .otp-box { background: #f8fafc; border: 2px dashed #cbd5e1; border-radius: 16px; padding: 25px; margin-bottom: 30px; }
                    .otp-code { font-size: 42px; font-weight: 900; color: #C5A021; letter-spacing: 10px; text-shadow: 1px 1px 0 #fff; }
                    .expiry { font-size: 13px; color: #94a3b8; font-weight: 600; }
                    .footer { padding: 30px; background: #f8fafc; border-top: 1px solid #f1f5f9; text-align: center; font-size: 12px; color: #94a3b8; }
                </style>
            </head>
            <body>
                <div class='email-wrapper'>
                    <div class='email-card'>
                        <div class='header'>
                            <h2 style='color:#C5A021; margin:0; font-size:28px;'>" . ($config['system_name'] ?? 'صلة') . "</h2>
                        </div>
                        <div class='body'>
                            <div class='title'>تحقق من هويتك</div>
                            <div class='subtitle'>أهلاً بك مجدداً. استخدم الرمز التالي لإكمال عملية تسجيل الدخول بأمان إلى حسابك.</div>
                            
                            <div class='otp-box'>
                                <div class='otp-code'>{$otp}</div>
                            </div>
                            
                            <div class='expiry'>هذا الرمز صالح لمدة 10 دقائق فقط.</div>
                        </div>
                        <div class='footer'>
                            جميع الحقوق محفوظة &copy; " . date('Y') . " " . ($config['system_name'] ?? 'منصة صلة') . "
                        </div>
                    </div>
                </div>
            </body>
            </html>
        ";

        $email->setMessage($message);
        
        if (!$email->send()) {
            log_message('error', 'OTP Email Error: ' . $email->printDebugger(['headers']));
            return false;
        }
        
        return true;
    }

    /**
     * Dashboard Overview Statistics
     * GET /api/dashboard
     */
    public function dashboard()
    {
        $session = $this->authenticateToken();
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        $data = [];

        if ($role === 'super_admin') {
            // Global aggregates
            $data['total_schools'] = $this->db->table('schools')->countAllResults();
            $data['total_students'] = $this->db->table('student')->countAllResults();
            $data['total_teachers'] = $this->db->table('teacher')->countAllResults();
            $data['pending_registrations'] = $this->db->table('registration_requests')->where('status', 'pending')->countAllResults();
            
            // Custom descriptive details
            $data['total_cities'] = $this->db->table('cities')->countAllResults();
            $data['total_admins'] = $this->db->table('admin')->countAllResults();

            $data['title'] = 'لوحة التحكم للمدير العام';
            $data['welcome_message'] = 'مرحباً بك في لوحة تحكم منصة السيلا';
        } elseif ($role === 'student') {
            // Students get their own home via GET /api/student/home; keep this minimal and scoped.
            $school = $this->school();
            $data['title'] = $school['name'] ?? 'صلة';
            $data['welcome_message'] = 'أهلاً، ' . ($this->user()['name'] ?? '');
            $data['current_year'] = $this->currentYear();
        } elseif ($role === 'teacher') {
            // Teacher specific details
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;

            $data['total_students'] = $this->db->table('student')->where('school', $schoolId)->countAllResults();
            $data['total_teachers'] = $this->db->table('teacher')->where('school', $schoolId)->countAllResults();
            $data['total_classes'] = $this->db->table('class')->where('school', $schoolId)->countAllResults();
            $data['pending_registrations'] = 0; // Teachers do not manage registrations
            
            $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
            $data['title'] = 'بوابة المعلم - ' . ($school ? $school['name'] : 'صلة');
            $data['welcome_message'] = 'أهلاً بك يا ' . ($teacher['name'] ?? 'معلمنا الفاضل');
        } else {
            // Admin specific details
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;

            $data['total_students'] = $this->db->table('student')->where('school', $schoolId)->countAllResults();
            $data['total_teachers'] = $this->db->table('teacher')->where('school', $schoolId)->countAllResults();
            $data['total_classes'] = $this->db->table('class')->where('school', $schoolId)->countAllResults();
            $data['pending_registrations'] = $this->db->table('registration_requests')->where('school_id', $schoolId)->where('status', 'pending')->countAllResults();

            // Figures for the admin home card
            $year = $this->currentYear();
            $data['current_year'] = $year;
            $data['enrolled_students'] = $this->db->table('enroll')->where('school', $schoolId)->where('year', $year)->countAllResults();
            $data['new_students_this_month'] = $this->db->table('student')->where('school', $schoolId)->where('activate_date >=', date('Y-m-01'))->countAllResults();
            $today = $this->db->table('attendance')
                ->select('COUNT(*) as n, SUM(CASE WHEN status IN (1,3) THEN 1 ELSE 0 END) as present')
                ->where('school', $schoolId)->where('timestamp', strtotime(date('Y-m-d')))
                ->get()->getRowArray();
            $data['attendance_today'] = [
                'recorded' => (int) ($today['n'] ?? 0),
                'present'  => (int) ($today['present'] ?? 0),
                'rate'     => !empty($today['n']) ? round($today['present'] * 100 / $today['n'], 1) : null,
            ];

            $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
            $data['school_name'] = $school['name'] ?? null;
            $data['title'] = $school ? $school['name'] : 'لوحة تحكم المدرسة';
            $data['welcome_message'] = 'أهلاً بك مجدداً في إدارة المدرسة';
        }

        return $this->response->setJSON([
            'status' => 'success',
            'data' => $data,
            'app_titles' => $this->getAppTitles()
        ]);
    }

    /**
     * Searchable Students Catalog
     * GET /api/students
     */
    public function students()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        // Determine school ID and current year
        if ($role === 'super_admin') {
            $schoolId = $this->request->getVar('school_id'); // Optionally filter by school
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;
        }

        $currentYear = $this->currentYear();

        // Fetch students via enroll table mapping
        $builder = $this->db->table('student s')
            ->select('s.student_id, s.name, s.phone, s.sex, s.activate, c.name as class_name, c.class_id, e.section_id, sec.name as section_name')
            ->join('enroll e', 'e.student_id = s.student_id', 'inner')
            ->join('class c', 'c.class_id = e.class_id', 'left')
            ->join('section sec', 'sec.section_id = e.section_id', 'left')
            ->where('e.year', $currentYear);

        if ($schoolId) {
            $builder->where('s.school', $schoolId);
        }

        // Optional filters used by the students screen
        if ($classFilter = (int) $this->request->getGet('class_id')) {
            $builder->where('e.class_id', $classFilter);
        }
        if ($sectionFilter = (int) $this->request->getGet('section_id')) {
            $builder->where('e.section_id', $sectionFilter);
        }
        $q = trim((string) $this->request->getGet('q'));
        if ($q !== '') {
            $builder->groupStart()->like('s.name', $q);
            if (ctype_digit($q)) {
                $builder->orWhere('s.student_id', (int) $q);
            }
            $builder->orLike('s.phone', $q)->groupEnd();
        }

        $students = $builder->orderBy('s.name', 'ASC')->get()->getResultArray();
        foreach ($students as &$row) {
            $row['image_url'] = $this->studentImageUrl((int) $row['student_id']);
        }
        unset($row);

        // Fetch classes to help mobile categorical listing
        $classBuilder = $this->db->table('class');
        if ($schoolId) {
            $classBuilder->where('school', $schoolId);
        }
        $classes = $classBuilder->get()->getResultArray();

        // Fetch sections to help mobile categorical listing
        $sectionBuilder = $this->db->table('section');
        if ($schoolId) {
            $sectionBuilder->where('school', $schoolId);
        }
        $sections = $sectionBuilder->get()->getResultArray();

        return $this->response->setJSON([
            'status' => 'success',
            'classes' => $classes,
            'sections' => $sections,
            'students' => $students
        ]);
    }

    /**
     * Take/Save Student Attendance
     * POST /api/attendance/save
     */
    public function saveAttendance()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $classId = (int) $this->input('class_id', 0);
        $sectionId = (int) $this->input('section_id', 0);
        $date = self::validDate($this->input('date'));
        $records = $this->input('records', []);
        $notes = $this->input('notes', []);

        // Parse records if sent as stringified JSON
        if (is_string($records)) {
            $records = json_decode($records, true);
        }
        if (is_string($notes)) {
            $notes = json_decode($notes, true);
        }

        if (!$classId || !$date || empty($records) || !is_array($records)) {
            return $this->response->setJSON([
                'status' => 'error',
                'message' => 'بيانات الحضور غير مكتملة'
            ])->setStatusCode(400);
        }

        $schoolId = $this->schoolId();
        if (!$this->db->table('class')->where('class_id', $classId)->where('school', $schoolId)->countAllResults()) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الصف غير موجود'])->setStatusCode(404);
        }
        $year = $this->currentYear();

        // Only students enrolled in this class (and section, when given) this year
        $enrolled = $this->db->table('enroll')->select('student_id, section_id')
            ->where('class_id', $classId)->where('school', $schoolId)->where('year', $year);
        if ($sectionId) {
            $enrolled->where('section_id', $sectionId);
        }
        $enrolledMap = array_column($enrolled->get()->getResultArray(), 'section_id', 'student_id');

        $this->db->transStart();
        $saved = 0;
        foreach ($records as $studentId => $status) {
            $studentId = (int) $studentId;
            $status = (int) $status; // 1 = present, 2 = absent, 3 = late, 4 = excused
            if (!isset($enrolledMap[$studentId]) || !in_array($status, [1, 2, 3, 4], true)) {
                continue;
            }
            $note = is_array($notes) ? (string) ($notes[$studentId] ?? '') : '';
            $this->writeAttendance($studentId, $date, $status, $note, $schoolId, $year, $classId, (int) $enrolledMap[$studentId]);
            $saved++;
        }
        $this->db->transComplete();

        if ($this->db->transStatus() === FALSE) {
            return $this->response->setJSON([
                'status' => 'error',
                'message' => 'فشلت عملية حفظ الحضور والغياب'
            ])->setStatusCode(500);
        }

        return $this->response->setJSON([
            'status' => 'success',
            'saved' => $saved,
            'message' => 'تم حفظ سجل الحضور والغياب بنجاح'
        ]);
    }

    /**
     * Pending Registration Requests
     * GET /api/registrations
     */
    public function registrations()
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        $statusFilter = (string) ($this->request->getGet('status') ?? 'pending');
        if (!in_array($statusFilter, ['pending', 'approved', 'rejected'], true)) {
            $statusFilter = 'pending';
        }

        $builder = $this->db->table('registration_requests r')
            ->select('r.id, r.name, r.phone, r.sex, r.class_id, r.school_id, r.status, r.created_at, c.name as class_name, s.name as school_name')
            ->join('class c', 'c.class_id = r.class_id', 'left')
            ->join('schools s', 's.ID = r.school_id', 'left')
            ->where('r.status', $statusFilter);

        $countBuilder = $this->db->table('registration_requests')->select('status, COUNT(*) as n')->groupBy('status');
        $schoolScope = $role === 'admin' ? $this->schoolId() : (int) ($this->request->getGet('school_id') ?? 0);
        if ($schoolScope) {
            $builder->where('r.school_id', $schoolScope);
            $countBuilder->where('school_id', $schoolScope);
        }

        $requests = $builder->orderBy('r.created_at', 'DESC')->limit(300)->get()->getResultArray();
        $counts = ['pending' => 0, 'approved' => 0, 'rejected' => 0];
        foreach ($countBuilder->get()->getResultArray() as $c) {
            $counts[$c['status']] = (int) $c['n'];
        }

        return $this->response->setJSON([
            'status' => 'success',
            'filter' => $statusFilter,
            'counts' => $counts,
            'requests' => $requests
        ]);
    }

    /**
     * Approve Registration Request
     * POST /api/registrations/approve/(:num)
     */
    public function approveRegistration($id)
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $request = $this->db->table('registration_requests')->where('id', $id)->get()->getRowArray();
        if (!$request) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'طلب الالتحاق غير موجود'])->setStatusCode(404);
        }
        if (($request['status'] ?? 'pending') !== 'pending') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'تمت معالجة هذا الطلب مسبقاً'])->setStatusCode(409);
        }

        // Security check for standard school administrators
        if ($session['role'] === 'admin') {
            $admin = $this->db->table('admin')->where('admin_id', $session['user_id'])->get()->getRowArray();
            if ((int)$request['school_id'] !== (int)$admin['school']) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك باعتماد هذا الطالب'])->setStatusCode(403);
            }
        }

        // Fetch school current scholastic year
        $school = $this->db->table('schools')->where('ID', $request['school_id'])->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        $this->db->transStart();

        // 1. Create Student record
        $studentData = [
            'name'      => $request['name'],
            'phone'     => $request['phone'],
            'sex'       => $request['sex'],
            'username'  => $request['phone'], // Default username is phone number
            'password'  => $request['phone'], // Default password is phone number
            'school'    => $request['school_id'],
            'class_id'  => $request['class_id'],
            'section_id'=> 1, // Section A by default
            'parent_id' => 0,
            'activate'  => 1,
            'activate_date' => date('Y-m-d')
        ];
        
        $this->db->table('student')->insert($studentData);
        $studentId = $this->db->insertID();

        // 2. Create Enrollment record
        $enrollData = [
            'student_id' => $studentId,
            'class_id'   => $request['class_id'],
            'section_id' => 1,
            'school'     => $request['school_id'],
            'year'       => $currentYear
        ];
        $this->db->table('enroll')->insert($enrollData);

        // 3. Mark request as approved
        $this->db->table('registration_requests')->where('id', $id)->update(['status' => 'approved']);

        $this->db->transComplete();

        if ($this->db->transStatus() === FALSE) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'فشلت عملية الاعتماد'])->setStatusCode(500);
        }

        // 4. Send notification via WhatsApp
        $this->notifyStudent($request['phone'], $request['name']);

        return $this->response->setJSON([
            'status' => 'success',
            'message' => 'تم اعتماد الطالب بنجاح، وإرسال رسالة ترحيبية وتفاصيل الدخول عبر الواتساب'
        ]);
    }

    /**
     * Reject Registration Request
     * POST /api/registrations/reject/(:num)
     */
    public function rejectRegistration($id)
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $request = $this->db->table('registration_requests')->where('id', $id)->get()->getRowArray();
        if (!$request) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'طلب الالتحاق غير موجود'])->setStatusCode(404);
        }
        if (($request['status'] ?? 'pending') !== 'pending') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'تمت معالجة هذا الطلب مسبقاً'])->setStatusCode(409);
        }

        // Security check for standard administrators
        if ($session['role'] === 'admin') {
            $admin = $this->db->table('admin')->where('admin_id', $session['user_id'])->get()->getRowArray();
            if ((int)$request['school_id'] !== (int)$admin['school']) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالتحكم في هذا الطلب'])->setStatusCode(403);
            }
        }

        if ($this->db->table('registration_requests')->where('id', $id)->update(['status' => 'rejected'])) {
            return $this->response->setJSON([
                'status' => 'success',
                'message' => 'تم رفض طلب الالتحاق بنجاح'
            ]);
        }

        return $this->response->setJSON([
            'status' => 'error',
            'message' => 'حدث خطأ أثناء رفض الطلب'
        ])->setStatusCode(500);
    }

    /**
     * Helper: WhatsApp Notification Sender
     */
    private function notifyStudent($phone, $name)
    {
        $apiKey = $this->db->table('settings')->where('type', 'textmebot_api_key')->get()->getRow()->description ?? '';
        if (empty($apiKey)) return;

        $text = urlencode("أهلاً {$name}، تم قبول طلب انضمامك لمنصتنا بنجاح. يمكنك الآن الدخول باستخدام رقم هاتفك كاسم مستخدم وكلمة مرور.");
        $url = "https://api.textmebot.com/send.php?recipient={$phone}&apikey={$apiKey}&text={$text}";

        $ch = curl_init();
        curl_setopt($ch, CURLOPT_URL, $url);
        curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
        curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, false);
        curl_exec($ch);
        curl_close($ch);
    }

    /**
     * Create Student
     * POST /api/students/create
     */
    public function createStudent()
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }
        if ($role === 'super_admin') {
            $schoolId = $json['school_id'] ?? $this->request->getPost('school_id') ?? $_REQUEST['school_id'] ?? '';
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'];
        }

        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        $name = $json['name'] ?? $this->request->getPost('name') ?? $_REQUEST['name'] ?? '';
        $phone = $json['phone'] ?? $this->request->getPost('phone') ?? $_REQUEST['phone'] ?? '';
        $sex = $json['sex'] ?? $this->request->getPost('sex') ?? $_REQUEST['sex'] ?? 'male';
        $classId = $json['class_id'] ?? $this->request->getPost('class_id') ?? $_REQUEST['class_id'] ?? '';

        if (empty($name) || empty($classId)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الاسم والصف الدراسي مطلوبان'])->setStatusCode(400);
        }
        if (!$schoolId || !$this->db->table('class')->where('class_id', $classId)->where('school', $schoolId)->countAllResults()) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الصف غير موجود في هذه المدرسة'])->setStatusCode(404);
        }

        $studentData = [
            'name' => $name,
            'phone' => $phone,
            'sex' => $sex,
            'username' => $phone ?: $name,
            'password' => password_hash($phone ?: '123456', PASSWORD_DEFAULT),
            'school' => $schoolId,
            'activate' => 1,
            'parent_id' => 0
        ];

        $this->db->transStart();
        $this->db->table('student')->insert($studentData);
        $studentId = $this->db->insertID();

        $enrollData = [
            'student_id' => $studentId,
            'class_id' => $classId,
            'section_id' => 1, // Default Section A
            'year' => $currentYear,
            'school' => $schoolId
        ];
        $this->db->table('enroll')->insert($enrollData);
        $this->db->transComplete();

        if ($this->db->transStatus() === false) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'فشل إضافة الطالب في قاعدة البيانات']);
        }

        return $this->response->setJSON(['status' => 'success', 'student_id' => (int) $studentId, 'message' => 'تم إضافة الطالب بنجاح']);
    }

    /**
     * Edit Student
     * POST /api/students/edit/(:num)
     */
    public function editStudent($id)
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }
        $name = $json['name'] ?? $this->request->getPost('name') ?? $_REQUEST['name'] ?? '';
        $phone = $json['phone'] ?? $this->request->getPost('phone') ?? $_REQUEST['phone'] ?? '';
        $sex = $json['sex'] ?? $this->request->getPost('sex') ?? $_REQUEST['sex'] ?? '';
        $classId = $json['class_id'] ?? $this->request->getPost('class_id') ?? $_REQUEST['class_id'] ?? '';

        if (empty($name) || empty($classId)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الاسم والصف الدراسي مطلوبان'])->setStatusCode(400);
        }
        $existing = $this->studentInScope((int) $id);
        if (!$existing) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الطالب غير موجود'])->setStatusCode(404);
        }
        if (!$this->db->table('class')->where('class_id', $classId)->where('school', $existing['school'])->countAllResults()) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الصف غير موجود في هذه المدرسة'])->setStatusCode(404);
        }

        $studentData = [
            'name' => $name,
            'phone' => $phone,
            'sex' => $sex ?: ($existing['sex'] ?? '')
        ];

        $this->db->transStart();
        $this->db->table('student')->where('student_id', $id)->update($studentData);
        $editYear = (string) ($this->db->table('schools')->where('ID', $existing['school'])->get()->getRow()->year ?? '');
        $this->db->table('enroll')->where('student_id', $id)->where('year', $editYear)->update(['class_id' => $classId]);
        $this->db->transComplete();

        if ($this->db->transStatus() === false) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'فشل تحديث بيانات الطالب']);
        }

        return $this->response->setJSON(['status' => 'success', 'message' => 'تم تحديث بيانات الطالب بنجاح']);
    }

    /**
     * Delete Student
     * POST /api/students/delete/(:num)
     */
    public function deleteStudent($id)
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        if (!$this->studentInScope((int) $id)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الطالب غير موجود'])->setStatusCode(404);
        }

        $this->db->transStart();
        $this->db->table('student')->where('student_id', $id)->delete();
        $this->db->table('enroll')->where('student_id', $id)->delete();
        $this->db->transComplete();

        if ($this->db->transStatus() === false) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'فشل حذف الطالب من قاعدة البيانات']);
        }

        return $this->response->setJSON(['status' => 'success', 'message' => 'تم حذف الطالب بنجاح']);
    }

    /**
     * Searchable Subjects Catalog
     * GET /api/subjects
     */
    public function subjects()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        // Determine school ID
        if ($role === 'super_admin') {
            $schoolId = $this->request->getVar('school_id'); // Optionally filter by school
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;
        }

        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        // Fetch subjects via subject table mapping
        $builder = $this->db->table('subject sub')
            ->select('sub.subject_id, sub.name, sub.total_mark, sub.pass_mark, c.name as class_name, c.class_id, t.name as teacher_name')
            ->join('class c', 'c.class_id = sub.class_id', 'left')
            ->join('teacher t', 't.teacher_id = sub.teacher_id', 'left');

        if ($schoolId) {
            $builder->where('sub.school', $schoolId);
        }

        $subjects = $builder->orderBy('sub.name', 'ASC')->get()->getResultArray();

        // Fetch classes to help mobile categorical listing
        $classBuilder = $this->db->table('class');
        if ($schoolId) {
            $classBuilder->where('school', $schoolId);
        }
        $classes = $classBuilder->get()->getResultArray();

        return $this->response->setJSON([
            'status' => 'success',
            'classes' => $classes,
            'subjects' => $subjects
        ]);
    }

    /**
     * Identify Student by QR Code (ID)
     * GET /api/students/identify/(:num)
     */
    public function identifyStudent($studentId)
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $student = $this->db->table('student s')
            ->select('s.*, c.name as class_name, e.year, sch.name as school_name')
            ->join('enroll e', 'e.student_id = s.student_id', 'left')
            ->join('class c', 'c.class_id = e.class_id', 'left')
            ->join('schools sch', 'sch.ID = s.school', 'left')
            ->where('s.student_id', $studentId)
            ->get()
            ->getRowArray();

        if (!$student || !$this->studentInScope((int) $studentId)) {
            return $this->response->setJSON([
                'status' => 'error',
                'message' => 'لم يتم العثور على طالب بهذا الرمز أو الهوية'
            ])->setStatusCode(404);
        }

        // Fetch parent details
        $parent = null;
        if (!empty($student['parent_id'])) {
            $parent = $this->db->table('users')->where('id', $student['parent_id'])->get()->getRowArray();
        }

        // Fetch recent attendance statistics
        $attendanceRaw = $this->db->table('attendance')
            ->where('student_id', $studentId)
            ->orderBy('timestamp', 'DESC')
            ->limit(10)
            ->get()
            ->getResultArray();

        $attendance = [];
        foreach ($attendanceRaw as $row) {
            $attendance[] = [
                'attendance_id' => $row['attendance_id'],
                'student_id' => $row['student_id'],
                'status' => $row['status'],
                'date' => date('Y-m-d', $row['timestamp'] ? (int)$row['timestamp'] : time()),
                'notes' => $row['notes'] ?? ''
            ];
        }

        return $this->response->setJSON([
            'status' => 'success',
            'data' => [
                'student' => [
                    'id' => (int)$student['student_id'],
                    'name' => $student['name'],
                    'phone' => $student['phone'] ?? 'غير مسجل',
                    'sex' => $student['sex'],
                    'username' => $student['username'] ?? '',
                    'class_name' => $student['class_name'] ?? 'غير معين',
                    'school_name' => $student['school_name'] ?? 'مدرسة السيلا',
                    'mother' => $student['mother'] ?? 'غير مسجل',
                    'nationalid' => $student['nationalid'] ?? 'غير مسجل',
                    'birthday' => $student['birthday'] ?? 'غير مسجل',
                    'image' => $student['image'] ?? '',
                    'image_url' => $this->studentImageUrl((int) $student['student_id']),
                    'activate' => (int)$student['activate'],
                    'parent_name' => $parent ? $parent['name'] : 'غير مسجل'
                ],
                'attendance' => $attendance
            ]
        ]);
    }

    /**
     * Get Authenticated Admin/Teacher Profile Details
     * GET /api/profile
     */
    public function profile()
    {
        $session = $this->authenticateToken();
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $userId = $session['user_id'];
        $role = $session['role'];

        if ($role === 'super_admin') {
            $user = $this->db->table('super')->where('super_id', $userId)->get()->getRowArray();
            if (!$user) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }
            return $this->response->setJSON([
                'status' => 'success',
                'user' => [
                    'id' => (int)$user['super_id'],
                    'name' => $user['name'] ?? '',
                    'username' => $user['username'] ?? '',
                    'email' => $user['email'] ?? '',
                    'phone' => $user['phone'] ?? '',
                    'role' => 'super_admin',
                    'school_name' => 'الإدارة العامة لمنصة صلة'
                ]
            ]);
        } else if ($role === 'student') {
            $user = $this->user();
            $school = $this->school();
            $enrol = $this->enrolment($this->userId(), $this->currentYear());
            return $this->response->setJSON([
                'status' => 'success',
                'user' => [
                    'id' => (int)$user['student_id'],
                    'name' => $user['name'] ?? '',
                    'username' => $user['username'] ?? '',
                    'email' => '',
                    'phone' => $user['phone'] ?? '',
                    'role' => 'student',
                    'school_name' => $school ? $school['name'] : '',
                    'class_name' => $enrol['class_name'] ?? null,
                    'section_name' => $enrol['section_name'] ?? null,
                    'image_url' => $this->studentImageUrl($this->userId())
                ]
            ]);
        } else if ($role === 'teacher') {
            $user = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            if (!$user) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }
            $school = $this->db->table('schools')->where('ID', $user['school'])->get()->getRowArray();

            return $this->response->setJSON([
                'status' => 'success',
                'user' => [
                    'id' => (int)$user['teacher_id'],
                    'name' => $user['name'] ?? '',
                    'username' => $user['email'] ?? $user['phone'] ?? '',
                    'email' => $user['email'] ?? '',
                    'phone' => $user['phone'] ?? '',
                    'role' => 'teacher',
                    'school_name' => $school ? $school['name'] : ''
                ]
            ]);
        } else if ($role === 'admin') {
            // Admin
            $user = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            if (!$user) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'المستخدم غير موجود'])->setStatusCode(404);
            }
            $school = $this->db->table('schools')->where('ID', $user['school'])->get()->getRowArray();

            return $this->response->setJSON([
                'status' => 'success',
                'user' => [
                    'id' => (int)$user['admin_id'],
                    'name' => $user['name'] ?? '',
                    'username' => $user['username'] ?? '',
                    'email' => $user['email'] ?? '',
                    'phone' => $user['phone'] ?? '',
                    'role' => 'admin',
                    'school_name' => $school ? $school['name'] : ''
                ]
            ]);
        }

        return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(403);
    }

    /**
     * Update Authenticated Admin/Teacher Profile Details
     * POST /api/profile/update
     */
    public function updateProfile()
    {
        $session = $this->authenticateToken();
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $userId = $session['user_id'];
        $role = $session['role'];

        $rawInput = file_get_contents('php://input');
        $json = json_decode($rawInput, true);
        if (!is_array($json)) {
            $json = [];
        }

        $name = $json['name'] ?? $this->request->getPost('name') ?? '';
        $username = $json['username'] ?? $this->request->getPost('username') ?? '';
        $email = $json['email'] ?? $this->request->getPost('email') ?? '';
        $phone = $json['phone'] ?? $this->request->getPost('phone') ?? '';
        $password = $json['password'] ?? $this->request->getPost('password') ?? '';

        if (empty($name) && $role !== 'student') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الاسم مطلوب'])->setStatusCode(400);
        }

        if ($role === 'student') {
            $updateData = [];
            if ($phone !== '') {
                $updateData['phone'] = $phone;
            }
            if (!empty($password)) {
                $updateData['password'] = password_hash($password, PASSWORD_DEFAULT);
            }
            if ($updateData) {
                $this->db->table('student')->where('student_id', $userId)->update($updateData);
            }
            return $this->profileUpdated(!empty($password));
        }

        if ($role === 'super_admin') {
            if (empty($username)) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم مطلوب'])->setStatusCode(400);
            }

            $exists = $this->db->table('super')
                ->where('super_id !=', $userId)
                ->where('username', $username)
                ->get()
                ->getRowArray();
            if ($exists) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم مستخدم بالفعل'])->setStatusCode(400);
            }

            $updateData = [
                'name' => $name,
                'username' => $username,
                'email' => $email,
                'phone' => $phone
            ];

            if (!empty($password)) {
                $updateData['password'] = password_hash($password, PASSWORD_DEFAULT);
            }

            $this->db->table('super')->where('super_id', $userId)->update($updateData);

            return $this->profileUpdated(!empty($password));
        } else if ($role === 'teacher') {
            if (!empty($email)) {
                $exists = $this->db->table('teacher')
                    ->where('teacher_id !=', $userId)
                    ->groupStart()
                        ->where('email', $email)
                    ->groupEnd()
                    ->get()
                    ->getRowArray();
                if ($exists) {
                    return $this->response->setJSON(['status' => 'error', 'message' => 'البريد الإلكتروني مستخدم بالفعل'])->setStatusCode(400);
                }
            }

            $updateData = [
                'name' => $name,
                'email' => $email,
                'phone' => $phone
            ];

            if (!empty($password)) {
                $updateData['password'] = password_hash($password, PASSWORD_DEFAULT);
            }

            $this->db->table('teacher')->where('teacher_id', $userId)->update($updateData);

            return $this->profileUpdated(!empty($password));
        } else if ($role === 'admin') {
            // Admin
            if (empty($username)) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم مطلوب'])->setStatusCode(400);
            }

            $exists = $this->db->table('admin')
                ->where('admin_id !=', $userId)
                ->where('username', $username)
                ->get()
                ->getRowArray();
            if ($exists) {
                return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم مستخدم بالفعل'])->setStatusCode(400);
            }

            $updateData = [
                'name' => $name,
                'username' => $username,
                'email' => $email,
                'phone' => $phone
            ];

            if (!empty($password)) {
                $updateData['password'] = password_hash($password, PASSWORD_DEFAULT);
            }

            $this->db->table('admin')->where('admin_id', $userId)->update($updateData);

            return $this->profileUpdated(!empty($password));
        }

        return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(403);
    }


    /**
     * Changing the password invalidates existing v2 tokens, so hand the app a new one.
     */
    private function profileUpdated(bool $passwordChanged)
    {
        $body = ['status' => 'success', 'message' => 'تم تحديث الملف الشخصي بنجاح'];
        if ($passwordChanged) {
            $issued = $this->tokens->issue($this->userId(), $this->role());
            $body['token'] = $issued['token'];
            $body['expires_at'] = $issued['expires_at'];
        }
        return $this->response->setJSON($body);
    }
    /**
     * Get Invoices/Financial Management List
     * GET /api/finance/invoices
     */
    public function invoices()
    {
        $session = $this->authenticateToken(['admin', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $schoolId = $this->schoolId();
        if (!$schoolId) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'يرجى تحديد المدرسة (school_id)'])->setStatusCode(400);
        }
        $currentYear = $this->currentYear();

        $invoices = $this->db->table('invoice i')
            ->select('i.*, s.name as student_name')
            ->join('student s', 's.student_id = i.student_id', 'left')
            ->where('i.school', $schoolId)
            ->where('i.year', $currentYear)
            ->orderBy('i.invoice_id', 'DESC')
            ->get()
            ->getResultArray();

        // Computed status (paid / partial / unpaid), optional ?status= filter and totals
        $filter = (string) ($this->request->getGet('status') ?? '');
        $summary = ['total' => 0.0, 'collected' => 0.0, 'remaining' => 0.0, 'count' => 0, 'paid' => 0, 'partial' => 0, 'unpaid' => 0];
        $list = [];
        foreach ($invoices as $inv) {
            $inv['payment_state'] = School::invoiceStatus($inv);
            $summary['total'] += (float) $inv['amount'];
            $summary['collected'] += (float) $inv['amount_paid'];
            $summary['remaining'] += max(0, (float) $inv['due']);
            $summary['count']++;
            $summary[$inv['payment_state']]++;
            if ($filter === '' || $filter === 'all' || $filter === $inv['payment_state']) {
                $list[] = $inv;
            }
        }

        return $this->response->setJSON([
            'status' => 'success',
            'year' => $currentYear,
            'currency' => 'د.ل',
            'summary' => $summary,
            'invoices' => $list
        ]);
    }

    /**
     * Print / Download PDF invoice
     * GET /api/finance/invoice/print/(:num)
     */
    public function printInvoice($id)
    {
        // Allowed with: a signed link from GET /api/finance/invoice/{id}/print-link,
        // or a bearer token. Unauthenticated access only while api.legacyCompat is on
        // (older app builds open this URL without credentials).
        $allowed = false;
        $sig = (string) $this->request->getGet('sig');
        if ($sig !== '') {
            $payload = \App\Libraries\ApiToken::readPayload($sig);
            $allowed = $payload && ($payload['k'] ?? '') === 'invoice' && (int) $payload['id'] === (int) $id;
        } elseif ($session = $this->authenticateToken(['admin', 'super_admin', 'student'])) {
            $inv = $this->db->table('invoice')->where('invoice_id', (int) $id)->get()->getRowArray();
            $allowed = $inv && (
                $session['role'] === 'super_admin'
                || ($session['role'] === 'admin' && (int) $inv['school'] === $this->schoolId())
                || ($session['role'] === 'student' && (int) $inv['student_id'] === $this->userId())
            );
        } else {
            $allowed = \App\Libraries\ApiToken::legacyCompat();
        }
        if (!$allowed) {
            return $this->response->setStatusCode(403)->setBody('<h2 dir="rtl">غير مصرح بعرض هذه الفاتورة أو انتهت صلاحية الرابط</h2>');
        }

        $invoice = $this->db->table('invoice i')
            ->select('i.*, s.name as student_name, s.phone as student_phone, c.name as class_name, sch.name as school_name')
            ->join('student s', 's.student_id = i.student_id', 'left')
            ->join('enroll e', 'e.student_id = s.student_id', 'left')
            ->join('class c', 'c.class_id = e.class_id', 'left')
            ->join('schools sch', 'sch.ID = i.school', 'left')
            ->where('i.invoice_id', $id)
            ->get()
            ->getRowArray();

        if (!$invoice) {
            echo "<h2>الفاتورة غير موجودة</h2>";
            return;
        }

        $amount = (double)$invoice['amount'];
        $paid = (double)$invoice['amount_paid'];
        $due = (double)$invoice['due'];

        $statusText = 'غير مدفوعة';
        if ($due <= 0) {
            $statusText = 'مدفوعة بالكامل';
        } elseif ($paid > 0) {
            $statusText = 'مدفوعة جزئياً';
        }

        $dateStr = date('Y/m/d', $invoice['creation_timestamp'] ? (int)$invoice['creation_timestamp'] : time());

        ?>
        <!DOCTYPE html>
        <html lang="ar" dir="rtl">
        <head>
            <meta charset="UTF-8">
            <title>فاتورة رقم #<?= $invoice['invoice_id'] ?></title>
            <link href="https://fonts.googleapis.com/css2?family=Cairo:wght@400;700;900&display=swap" rel="stylesheet">
            <style>
                body {
                    font-family: 'Cairo', sans-serif;
                    background-color: #f8fafc;
                    margin: 0;
                    padding: 40px;
                    color: #1e293b;
                }
                .invoice-card {
                    max-width: 800px;
                    margin: 0 auto;
                    background: #fff;
                    padding: 40px;
                    border-radius: 20px;
                    box-shadow: 0 4px 6px -1px rgba(0,0,0,0.1);
                    border: 1px solid #e2e8f0;
                }
                .header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    border-bottom: 2px solid #e2e8f0;
                    padding-bottom: 20px;
                    margin-bottom: 30px;
                }
                .logo-section h1 {
                    color: #192a56;
                    margin: 0;
                    font-size: 26px;
                    font-weight: 900;
                }
                .logo-section p {
                    color: #c5a021;
                    margin: 5px 0 0 0;
                    font-weight: 700;
                }
                .title-section {
                    text-align: left;
                }
                .title-section h2 {
                    margin: 0;
                    color: #192a56;
                    font-size: 22px;
                }
                .title-section p {
                    margin: 5px 0 0 0;
                    color: #64748b;
                }
                .details-grid {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 30px;
                    margin-bottom: 40px;
                }
                .details-block h3 {
                    margin-top: 0;
                    color: #192a56;
                    border-bottom: 1px solid #e2e8f0;
                    padding-bottom: 8px;
                    font-size: 16px;
                }
                .details-block p {
                    margin: 8px 0;
                    font-size: 14px;
                }
                .details-block strong {
                    color: #64748b;
                }
                .invoice-table {
                    width: 100%;
                    border-collapse: collapse;
                    margin-bottom: 40px;
                }
                .invoice-table th, .invoice-table td {
                    padding: 12px 15px;
                    text-align: right;
                    border-bottom: 1px solid #e2e8f0;
                }
                .invoice-table th {
                    background-color: #f8fafc;
                    color: #192a56;
                    font-weight: 700;
                }
                .totals-section {
                    margin-right: auto;
                    width: 300px;
                    margin-bottom: 40px;
                }
                .total-row {
                    display: flex;
                    justify-content: space-between;
                    padding: 10px 0;
                    border-bottom: 1px solid #f1f5f9;
                    font-size: 14px;
                }
                .total-row.grand-total {
                    border-bottom: none;
                    font-size: 18px;
                    font-weight: 900;
                    color: #192a56;
                    background-color: #f8fafc;
                    padding: 10px 15px;
                    border-radius: 10px;
                }
                .footer-note {
                    text-align: center;
                    color: #94a3b8;
                    font-size: 12px;
                    border-top: 1px solid #e2e8f0;
                    padding-top: 20px;
                    margin-top: 40px;
                }
                .print-actions {
                    max-width: 800px;
                    margin: 0 auto 20px auto;
                    display: flex;
                    justify-content: flex-end;
                }
                .print-btn {
                    background-color: #192a56;
                    color: white;
                    border: none;
                    padding: 10px 20px;
                    border-radius: 10px;
                    cursor: pointer;
                    font-family: 'Cairo', sans-serif;
                    font-weight: bold;
                    display: flex;
                    align-items: center;
                    gap: 8px;
                }
                .print-btn:hover {
                    background-color: #111e3d;
                }
                @media print {
                    body {
                        background-color: #fff;
                        padding: 0;
                    }
                    .invoice-card {
                        box-shadow: none;
                        border: none;
                        padding: 0;
                    }
                    .print-actions {
                        display: none;
                    }
                }
            </style>
        </head>
        <body>
            <div class="print-actions">
                <button onclick="window.print()" class="print-btn">
                    <span>طباعة الفاتورة أو حفظها كـ PDF</span>
                </button>
            </div>
            <div class="invoice-card">
                <div class="header">
                    <div class="logo-section">
                        <h1><?= htmlspecialchars($invoice['school_name'] ?? 'مدرسة السيلا الذكية') ?></h1>
                        <p>بوابة الشؤون المالية والمدفوعات</p>
                    </div>
                    <div class="title-section">
                        <h2>فاتورة مالية رسمية</h2>
                        <p>رقم الفاتورة: #<?= $invoice['invoice_id'] ?></p>
                    </div>
                </div>

                <div class="details-grid">
                    <div class="details-block">
                        <h3>بيانات الطالب</h3>
                        <p><strong>الاسم:</strong> <?= htmlspecialchars($invoice['student_name'] ?? 'غير مسجل') ?></p>
                        <p><strong>معرف الطالب:</strong> <?= htmlspecialchars($invoice['student_id'] ?? '-') ?></p>
                        <p><strong>الصف الدراسي:</strong> <?= htmlspecialchars($invoice['class_name'] ?? 'غير معين') ?></p>
                        <p><strong>الهاتف:</strong> <?= htmlspecialchars($invoice['student_phone'] ?? 'غير مسجل') ?></p>
                    </div>
                    <div class="details-block" style="text-align: left;">
                        <h3>تفاصيل الفاتورة</h3>
                        <p><strong>تاريخ الإصدار:</strong> <?= $dateStr ?></p>
                        <p><strong>العام الدراسي:</strong> <?= htmlspecialchars($invoice['year'] ?? '-') ?></p>
                        <p><strong>حالة الدفع:</strong> 
                            <span style="font-weight: bold; color: <?= $due <= 0 ? '#16a34a' : ($paid > 0 ? '#d97706' : '#dc2626') ?>;">
                                <?= $statusText ?>
                            </span>
                        </p>
                        <?php if (!empty($invoice['payment_method'])): ?>
                            <p><strong>طريقة الدفع:</strong> <?= htmlspecialchars($invoice['payment_method']) ?></p>
                        <?php endif; ?>
                    </div>
                </div>

                <table class="invoice-table">
                    <thead>
                        <tr>
                            <th>البيان والتفاصيل</th>
                            <th style="text-align: left;">المبلغ الإجمالي</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr>
                            <td>
                                <strong><?= htmlspecialchars($invoice['title'] ?? '') ?></strong>
                                <?php if (!empty($invoice['description'])): ?>
                                    <br><span style="font-size: 12px; color: #64748b;"><?= htmlspecialchars($invoice['description']) ?></span>
                                <?php endif; ?>
                            </td>
                            <td style="text-align: left; font-weight: bold;"><?= number_format($amount, 2) ?> د.ل</td>
                        </tr>
                    </tbody>
                </table>

                <div class="totals-section">
                    <div class="total-row">
                        <span>المبلغ الإجمالي:</span>
                        <span><?= number_format($amount, 2) ?> د.ل</span>
                    </div>
                    <div class="total-row" style="color: #16a34a;">
                        <span>المبلغ المدفوع:</span>
                        <span><?= number_format($paid, 2) ?> د.ل</span>
                    </div>
                    <div class="total-row grand-total" style="color: <?= $due <= 0 ? '#16a34a' : '#dc2626' ?>;">
                        <span>المبلغ المستحق:</span>
                        <span><?= number_format($due, 2) ?> د.ل</span>
                    </div>
                </div>

                <div class="footer-note">
                    <p>هذه الفاتورة تم إنشاؤها وتأكيدها إلكترونياً من خلال نظام إدارة مدرسة السيلا.</p>
                    <p>شكراً لتعاونكم وثقتكم بنا.</p>
                </div>
            </div>
            <script>
                window.onload = function() {
                    setTimeout(function() {
                        window.print();
                    }, 500);
                }
            </script>
        </body>
        </html>
        <?php
    }

    /**
     * Get marks registration filters/options
     * GET /api/academic/marks/options
     */
    public function marksOptions()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        if ($role === 'super_admin') {
            $schoolId = $this->request->getVar('school_id') ?? 1;
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;
        }

        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        $classes = $this->db->table('class')->where('school', $schoolId)->orderBy('name', 'ASC')->get()->getResultArray();
        $sections = $this->db->table('section')->where('school', $schoolId)->orderBy('name', 'ASC')->get()->getResultArray();
        $subjects = $this->db->table('subject')->where('school', $schoolId)->orderBy('name', 'ASC')->get()->getResultArray();

        return $this->response->setJSON([
            'status' => 'success',
            'classes' => $classes,
            'sections' => $sections,
            'subjects' => $subjects,
            'current_year' => $currentYear
        ]);
    }

    /**
     * Get students and distribution list for marks registration
     * GET /api/academic/marks/list
     */
    public function marksList()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $classId = (int)$this->request->getGet('class_id');
        $sectionId = (int)$this->request->getGet('section_id');
        $subjectId = (int)$this->request->getGet('subject_id');

        if (!$classId || !$sectionId || !$subjectId) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'جميع الفلاتر مطلوبة'])->setStatusCode(400);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        if ($role === 'super_admin') {
            $schoolId = $this->request->getVar('school_id') ?? 1;
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;
        }

        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        // The subject must belong to the caller's school and to the chosen class
        $subjectRow = $this->db->table('subject')->where('subject_id', $subjectId)->where('school', $schoolId)->get()->getRowArray();
        if (!$subjectRow || (int) $subjectRow['class_id'] !== (int) $classId) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'المادة غير موجودة في هذا الصف'])->setStatusCode(404);
        }

        // Load subject distribution
        $distribution = $this->db->table('subject_mark_distribution')
            ->where('subject_id', $subjectId)
            ->where('year', $currentYear)
            ->orderBy('id', 'ASC')
            ->get()->getResultArray();

        // If distribution is empty, create a default component using subject max marks
        if (empty($distribution)) {
            $subject = $this->db->table('subject')->where('subject_id', $subjectId)->get()->getRowArray();
            $totalMark = $subject ? (float)$subject['total_mark'] : 100;
            $distribution = [
                [
                    'id' => 0,
                    'subject_id' => $subjectId,
                    'name' => 'الامتحان النهائي',
                    'max_mark' => $totalMark,
                    'year' => $currentYear
                ]
            ];
        }

        // Get students and their existing marks
        $students = $this->db->table('student s')
            ->select('s.student_id, s.name as student_name, m.total_obtained, m.total_possible, m.comment, m.marks_json')
            ->join('enroll e', 'e.student_id = s.student_id')
            ->join('subject_marks m', "m.student_id = s.student_id AND m.subject_id = $subjectId AND m.year = '$currentYear'", 'left')
            ->where('e.class_id', $classId)
            ->where('e.section_id', $sectionId)
            ->where('e.year', $currentYear)
            ->orderBy('s.name', 'ASC')
            ->get()->getResultArray();

        return $this->response->setJSON([
            'status' => 'success',
            'distribution' => $distribution,
            'students' => $students
        ]);
    }

    /**
     * Save student marks
     * POST /api/academic/marks/save
     */
    public function saveMarks()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $input = $this->request->getJSON(true);
        if (!$input) {
            $input = $this->request->getPost();
        }

        $classId = isset($input['class_id']) ? (int)$input['class_id'] : null;
        $sectionId = isset($input['section_id']) ? (int)$input['section_id'] : null;
        $subjectId = isset($input['subject_id']) ? (int)$input['subject_id'] : null;
        $marksData = isset($input['marks']) ? $input['marks'] : [];

        if (!$classId || !$sectionId || !$subjectId || empty($marksData)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'بيانات رصد الدرجات غير مكتملة'])->setStatusCode(400);
        }

        $role = $session['role'];
        $userId = $session['user_id'];

        if ($role === 'super_admin') {
            $schoolId = $input['school_id'] ?? 1;
        } elseif ($role === 'teacher') {
            $teacher = $this->db->table('teacher')->where('teacher_id', $userId)->get()->getRowArray();
            $schoolId = $teacher['school'] ?? 0;
        } else {
            $admin = $this->db->table('admin')->where('admin_id', $userId)->get()->getRowArray();
            $schoolId = $admin['school'] ?? 0;
        }

        $school = $this->db->table('schools')->where('ID', $schoolId)->get()->getRowArray();
        $currentYear = $school ? $school['year'] : '2025-2026';

        // The subject must belong to the caller's school and to the chosen class
        $subjectRow = $this->db->table('subject')->where('subject_id', $subjectId)->where('school', $schoolId)->get()->getRowArray();
        if (!$subjectRow || (int) $subjectRow['class_id'] !== (int) $classId) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'المادة غير موجودة في هذا الصف'])->setStatusCode(404);
        }

        $enrolledIds = array_map('intval', array_column($this->db->table('enroll')->select('student_id')
            ->where('class_id', $classId)->where('section_id', $sectionId)->where('year', $currentYear)
            ->get()->getResultArray(), 'student_id'));

        // Save each student's marks
        foreach ($marksData as $studentMark) {
            $studentId = (int)($studentMark['student_id'] ?? 0);
            if (!in_array($studentId, $enrolledIds, true)) {
                continue;
            }
            $scores = isset($studentMark['scores']) ? $studentMark['scores'] : [];
            $comment = isset($studentMark['comment']) ? $studentMark['comment'] : '';

            $totalObtained = 0.0;
            foreach ($scores as $compName => $scoreVal) {
                $totalObtained += (float)$scoreVal;
            }

            $totalPossible = isset($studentMark['total_possible']) ? (float)$studentMark['total_possible'] : 100.0;

            // Check if record exists
            $check = $this->db->table('subject_marks')
                ->where('student_id', $studentId)
                ->where('subject_id', $subjectId)
                ->where('year', $currentYear)
                ->get()->getRowArray();

            $data = [
                'student_id' => $studentId,
                'subject_id' => $subjectId,
                'class_id' => $classId,
                'section_id' => $sectionId,
                'school_id' => $schoolId,
                'marks_json' => json_encode($scores),
                'total_obtained' => $totalObtained,
                'total_possible' => $totalPossible,
                'comment' => $comment,
                'year' => $currentYear
            ];

            if ($check) {
                $this->db->table('subject_marks')
                    ->where('id', $check['id'])
                    ->update($data);
            } else {
                $this->db->table('subject_marks')
                    ->insert($data);
            }
        }

        return $this->response->setJSON([
            'status' => 'success',
            'message' => 'تم حفظ ورصد الدرجات بنجاح'
        ]);
    }

    /**
     * Upload Student Photo
     * POST /api/students/upload_photo
     */
    public function uploadStudentPhoto()
    {
        $session = $this->authenticateToken(['admin', 'teacher', 'super_admin']);
        if (!$session) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }

        $studentId = $this->request->getPost('student_id');
        if (empty($studentId)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'رمز الطالب مطلوب']);
        }

        $file = $this->request->getFile('photo');
        if (!$file || !$file->isValid()) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الملف غير صالح أو لم يتم تحميل أي صورة']);
        }

        // Validate that the student exists and is in the caller's school
        $student = $this->studentInScope((int) $studentId);
        if (!$student) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الطالب غير موجود'])->setStatusCode(404);
        }
        if (!in_array(strtolower((string) $file->getMimeType()), ['image/jpeg', 'image/png', 'image/webp'], true) || $file->getSize() > 5 * 1024 * 1024) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'يجب أن تكون الصورة JPG أو PNG بحجم أقل من 5 ميجابايت'])->setStatusCode(400);
        }
        $studentId = (int) $student['student_id'];

        // Save the photo in upload/student_images/ with name [studentId].jpg
        $newName = $studentId . '.jpg';
        $uploadDir = FCPATH . 'upload/student_images/';
        
        // Ensure directory exists
        if (!is_dir($uploadDir)) {
            mkdir($uploadDir, 0755, true);
        }

        if ($file->move($uploadDir, $newName, true)) {
            return $this->response->setJSON([
                'status' => 'success',
                'message' => 'تم تحميل وحفظ صورة الطالب بنجاح',
                'image_url' => base_url('upload/student_images/' . $newName . '?v=' . time())
            ]);
        }

        return $this->response->setJSON(['status' => 'error', 'message' => 'فشل حفظ ملف الصورة في الخادم']);
    }

    /**
     * Super Admin: Get Cities List
     * GET /api/superadmin/cities
     */
    public function getCities()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $cities = $this->db->table('cities')->get()->getResultArray();
        foreach ($cities as &$city) {
            $city['schools_count'] = $this->db->table('schools')->where('city', $city['ID'])->countAllResults();
        }
        return $this->response->setJSON(['status' => 'success', 'cities' => $cities]);
    }

    /**
     * Super Admin: Create City
     * POST /api/superadmin/cities/create
     */
    public function createCity()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $name = $json['name'] ?? '';
        if (empty($name)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المدينة مطلوب'])->setStatusCode(400);
        }
        $this->db->table('cities')->insert(['name' => $name]);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم إضافة المدينة بنجاح']);
    }

    /**
     * Super Admin: Update City
     * POST /api/superadmin/cities/edit/(:num)
     */
    public function updateCity($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $name = $json['name'] ?? '';
        if (empty($name)) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المدينة مطلوب'])->setStatusCode(400);
        }
        $this->db->table('cities')->where('ID', $id)->update(['name' => $name]);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم تحديث المدينة بنجاح']);
    }

    /**
     * Super Admin: Delete City
     * POST /api/superadmin/cities/delete/(:num)
     */
    public function deleteCity($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $schoolsCount = $this->db->table('schools')->where('city', $id)->countAllResults();
        if ($schoolsCount > 0) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'لا يمكن حذف المدينة لوجود مدارس مرتبطة بها'])->setStatusCode(400);
        }
        $this->db->table('cities')->where('ID', $id)->delete();
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم حذف المدينة بنجاح']);
    }

    /**
     * Super Admin: Get Schools List
     * GET /api/superadmin/schools
     */
    public function getSchools()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $schools = $this->db->table('schools')
            ->select('schools.*, cities.name as city_name')
            ->join('cities', 'cities.ID = schools.city', 'left')
            ->get()
            ->getResultArray();
        return $this->response->setJSON(['status' => 'success', 'schools' => $schools]);
    }

    /**
     * Super Admin: Create School
     * POST /api/superadmin/schools/create
     */
    public function createSchool()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $data = [
            'name'    => $json['name'] ?? '',
            'city'    => $json['city'] ?? null,
            'address' => $json['address'] ?? '',
            'email'   => $json['email'] ?? '',
            'year'    => $json['year'] ?? '2025-2026',
            'manager' => $json['manager'] ?? '',
            'exams_manager' => $json['exams_manager'] ?? '',
            'status'  => 1
        ];
        if (empty($data['name'])) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المدرسة مطلوب'])->setStatusCode(400);
        }
        $this->db->table('schools')->insert($data);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم إضافة المدرسة بنجاح']);
    }

    /**
     * Super Admin: Update School
     * POST /api/superadmin/schools/edit/(:num)
     */
    public function updateSchool($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $data = [
            'name'    => $json['name'] ?? '',
            'city'    => $json['city'] ?? null,
            'address' => $json['address'] ?? '',
            'email'   => $json['email'] ?? '',
            'year'    => $json['year'] ?? '2025-2026',
            'manager' => $json['manager'] ?? '',
            'exams_manager' => $json['exams_manager'] ?? ''
        ];
        if (empty($data['name'])) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المدرسة مطلوب'])->setStatusCode(400);
        }
        $this->db->table('schools')->where('ID', $id)->update($data);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم تحديث بيانات المدرسة بنجاح']);
    }

    /**
     * Super Admin: Delete School
     * POST /api/superadmin/schools/delete/(:num)
     */
    public function deleteSchool($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $studentsCount = $this->db->table('student')->where('school', $id)->countAllResults();
        $teachersCount = $this->db->table('teacher')->where('school', $id)->countAllResults();
        if ($studentsCount > 0 || $teachersCount > 0) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'لا يمكن حذف المدرسة لوجود طلاب أو معلمين مسجلين بها'])->setStatusCode(400);
        }
        $this->db->table('schools')->where('ID', $id)->delete();
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم حذف المدرسة بنجاح']);
    }

    /**
     * Super Admin: Get Admins List
     * GET /api/superadmin/admins
     */
    public function getAdmins()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $admins = $this->db->table('admin')
            ->select('admin.admin_id, admin.name, admin.username, admin.email, admin.phone, admin.school, admin.status, schools.name as school_name')
            ->join('schools', 'schools.ID = admin.school', 'left')
            ->get()
            ->getResultArray();
        return $this->response->setJSON(['status' => 'success', 'admins' => $admins]);
    }

    /**
     * Super Admin: Create Admin Account
     * POST /api/superadmin/admins/create
     */
    public function createAdmin()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $data = [
            'name'         => $json['name'] ?? '',
            'school'       => $json['school'] ?? null,
            'username'     => $json['username'] ?? '',
            'password'     => password_hash($json['password'] ?? '123456', PASSWORD_DEFAULT),
            'phone'        => $json['phone'] ?? '',
            'email'        => $json['email'] ?? '',
            'status'       => 1,
            'owner_status' => 1
        ];
        if (empty($data['name']) || empty($data['username'])) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الاسم واسم المستخدم مطلوبان'])->setStatusCode(400);
        }
        $exists = $this->db->table('admin')->where('username', $data['username'])->countAllResults();
        if ($exists > 0) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم موجود بالفعل'])->setStatusCode(400);
        }
        $this->db->table('admin')->insert($data);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم إنشاء حساب المسؤول بنجاح']);
    }

    /**
     * Super Admin: Update Admin Account
     * POST /api/superadmin/admins/edit/(:num)
     */
    public function updateAdmin($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $data = [
            'name'     => $json['name'] ?? '',
            'school'   => $json['school'] ?? null,
            'username' => $json['username'] ?? '',
            'phone'    => $json['phone'] ?? '',
            'email'    => $json['email'] ?? ''
        ];
        if (empty($data['name']) || empty($data['username'])) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'الاسم واسم المستخدم مطلوبان'])->setStatusCode(400);
        }
        $exists = $this->db->table('admin')->where('username', $data['username'])->where('admin_id !=', $id)->countAllResults();
        if ($exists > 0) {
            return $this->response->setJSON(['status' => 'error', 'message' => 'اسم المستخدم موجود بالفعل'])->setStatusCode(400);
        }
        if (!empty($json['password'])) {
            $data['password'] = password_hash($json['password'], PASSWORD_DEFAULT);
        }
        $this->db->table('admin')->where('admin_id', $id)->update($data);
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم تحديث بيانات المسؤول بنجاح']);
    }

    /**
     * Super Admin: Delete Admin Account
     * POST /api/superadmin/admins/delete/(:num)
     */
    public function deleteAdmin($id)
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $this->db->table('admin')->where('admin_id', $id)->delete();
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم حذف حساب المسؤول بنجاح']);
    }

    /**
     * Super Admin: Get Settings
     * GET /api/superadmin/settings
     */
    public function getSettings()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $settings = $this->db->table('settings')->get()->getResultArray();
        return $this->response->setJSON(['status' => 'success', 'settings' => $settings]);
    }

    /**
     * Super Admin: Update Settings
     * POST /api/superadmin/settings/update
     */
    public function updateSettings()
    {
        $session = $this->authenticateToken();
        if (!$session || $session['role'] !== 'super_admin') {
            return $this->response->setJSON(['status' => 'error', 'message' => 'غير مصرح لك بالوصول'])->setStatusCode(401);
        }
        $json = json_decode(file_get_contents('php://input'), true) ?? $_POST;
        $settings = $json['settings'] ?? [];
        if (!empty($settings)) {
            foreach ($settings as $type => $description) {
                $exists = $this->db->table('settings')->where('type', $type)->get()->getRowArray();
                if ($exists) {
                    $this->db->table('settings')->where('type', $type)->update(['description' => $description]);
                } else {
                    $this->db->table('settings')->insert(['type' => $type, 'description' => $description]);
                }
            }
        }
        return $this->response->setJSON(['status' => 'success', 'message' => 'تم حفظ إعدادات النظام بنجاح']);
    }
}

