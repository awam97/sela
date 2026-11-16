<?php

namespace Tests\Feature;

use App\Libraries\ApiToken;
use CodeIgniter\Test\CIUnitTestCase;
use CodeIgniter\Test\FeatureTestTrait;

/**
 * End-to-end checks of the mobile API against an in-memory SQLite database
 * holding a minimal copy of the tables the API reads.
 *
 * Run: vendor/bin/phpunit
 */
final class MobileApiTest extends CIUnitTestCase
{
    use FeatureTestTrait;

    protected $db;

    protected function setUp(): void
    {
        parent::setUp();
        putenv('api.legacyCompat=true');
        $_ENV['api.legacyCompat'] = 'true';
        cache()->clean();

        $this->db = \Config\Database::connect('tests');
        foreach ($this->schema() as $sql) {
            $this->db->query($sql);
        }
        $this->seed();
    }

    protected function tearDown(): void
    {
        foreach (array_keys($this->tables()) as $t) {
            $this->db->query("DROP TABLE IF EXISTS {$t}");
        }
        parent::tearDown();
    }

    // ------------------------------------------------------------------

    public function testAdminLoginReturnsExpiringToken(): void
    {
        $res = $this->post('api/login', ['username' => 'admin1', 'password' => 'secret1']);
        $res->assertStatus(200);
        $json = json_decode($res->getJSON(), true);
        $this->assertSame('success', $json['status']);
        $this->assertStringStartsWith('v2.', $json['token']);

        $me = $this->withHeaders(['Authorization' => 'Bearer ' . $json['token']])->get('api/me');
        $me->assertStatus(200);
        $meJson = json_decode($me->getJSON(), true);
        $this->assertSame('admin', $meJson['user']['role']);
        $this->assertSame(1, $meJson['user']['school_id']);
        $this->assertGreaterThan(time(), $meJson['token_expires_at']);
    }

    public function testOtpTokenDoesNotLeakTheCodeAndLimitsGuesses(): void
    {
        $this->db->table('settings')->where('type', 'whatsapp_otp_enabled')->update(['description' => 'true']);

        $login = json_decode($this->post('api/login', ['username' => 'admin1', 'password' => 'secret1'])->getJSON(), true);
        $this->assertSame('otp_required', $login['status']);

        $send = json_decode($this->post('api/send-otp', ['temp_token' => $login['temp_token'], 'method' => 'whatsapp'])->getJSON(), true);
        $this->assertSame('success', $send['status']);

        [$body] = explode('.', $send['otp_token']);
        $payload = json_decode(ApiToken::b64urlDecode($body), true);
        $this->assertArrayNotHasKey('otp', $payload);
        $this->assertArrayHasKey('h', $payload);

        for ($i = 0; $i < 5; $i++) {
            $this->post('api/verify-otp', ['otp_token' => $send['otp_token'], 'code' => '000000'])->assertStatus(401);
        }
        $this->post('api/verify-otp', ['otp_token' => $send['otp_token'], 'code' => '000000'])->assertStatus(429);
    }

    public function testStudentCannotUseStaffEndpointsOrEditAdmins(): void
    {
        $token = $this->tokenFor(1, 'student');
        $h = ['Authorization' => 'Bearer ' . $token];

        $this->withHeaders($h)->get('api/students')->assertStatus(401);
        $this->withHeaders($h)->get('api/students/2')->assertStatus(403);
        $this->withHeaders($h)->get('api/finance/invoices')->assertStatus(401);

        // Previously a student fell into the admin branch and could rename admin #1.
        $this->withHeaders($h)->withBodyFormat('json')->post('api/profile/update', ['name' => 'hacked', 'username' => 'hacked'])->assertStatus(200);
        $this->assertSame('admin1', $this->db->table('admin')->where('admin_id', 1)->get()->getRow()->username);
    }

    public function testAdminCannotReachAnotherSchoolsStudent(): void
    {
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'admin')];
        $this->withHeaders($h)->get('api/students/1')->assertStatus(200);
        $this->withHeaders($h)->get('api/students/3')->assertStatus(404);           // student 3 is in school 2
        $this->withHeaders($h)->get('api/students/identify/3')->assertStatus(404);
        $this->withHeaders($h)->post('api/students/delete/3')->assertStatus(404);
        $this->assertSame(1, $this->db->table('student')->where('student_id', 3)->countAllResults());
    }

    public function testAttendanceSaveRosterAndScan(): void
    {
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'teacher')];
        $date = date('Y-m-d');

        $this->withHeaders($h)->withBodyFormat('json')->post('api/attendance/save', [
            'class_id' => 10, 'section_id' => 100, 'date' => $date, 'records' => ['1' => '1', '2' => '2', '3' => '1'],
        ])->assertStatus(200);
        // Student 3 belongs to another school and must be ignored
        $this->assertSame(2, $this->db->table('attendance')->countAllResults());
        $this->assertSame(strtotime($date), (int) $this->db->table('attendance')->where('student_id', 1)->get()->getRow()->timestamp);

        $roster = json_decode($this->withHeaders($h)->get("api/attendance?class_id=10&section_id=100&date={$date}")->getJSON(), true);
        $this->assertSame(['present' => 1, 'absent' => 1, 'late' => 0, 'excused' => 0, 'total' => 2], $roster['summary']);

        $scan = json_decode($this->withHeaders($h)->withBodyFormat('json')->post('api/attendance/scan', ['qr' => '2', 'status' => 3])->getJSON(), true);
        $this->assertSame('success', $scan['status']);
        $this->assertSame(3, (int) $this->db->table('attendance')->where('student_id', 2)->get()->getRow()->status);
        $this->assertSame(2, $this->db->table('attendance')->countAllResults());

        $this->withHeaders($h)->withBodyFormat('json')->post('api/attendance/scan', ['qr' => '3'])->assertStatus(404);
    }

    public function testLogoutAndPasswordChangeRevokeTokens(): void
    {
        $token = $this->tokenFor(1, 'admin');
        $h = ['Authorization' => 'Bearer ' . $token];
        $this->withHeaders($h)->post('api/logout')->assertStatus(200);
        $this->withHeaders($h)->get('api/me')->assertStatus(401);

        $token2 = $this->tokenFor(1, 'admin');
        $res = json_decode($this->withHeaders(['Authorization' => 'Bearer ' . $token2])->withBodyFormat('json')
            ->post('api/profile/password', ['current_password' => 'secret1', 'new_password' => 'newpass1'])->getJSON(), true);
        $this->assertSame('success', $res['status']);
        $this->withHeaders(['Authorization' => 'Bearer ' . $token2])->get('api/me')->assertStatus(401);
        $this->withHeaders(['Authorization' => 'Bearer ' . $res['token']])->get('api/me')->assertStatus(200);
    }

    public function testLegacyTokensOnlyWhileCompatIsOn(): void
    {
        $legacy = '1:admin:' . hash_hmac('sha256', '1:admin', 'sela_secure_api_key_2026');
        $this->withHeaders(['Authorization' => 'Bearer ' . $legacy])->get('api/me')->assertStatus(200);

        putenv('api.legacyCompat=false');
        $_ENV['api.legacyCompat'] = 'false';
        $this->withHeaders(['Authorization' => 'Bearer ' . $legacy])->get('api/me')->assertStatus(401);
        $this->get('api/finance/invoice/print/1')->assertStatus(403);
    }

    public function testInvoicePrintLinkAndFinanceSummary(): void
    {
        putenv('api.legacyCompat=false');
        $_ENV['api.legacyCompat'] = 'false';
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'admin')];

        $sum = json_decode($this->withHeaders($h)->get('api/finance/invoices?status=partial')->getJSON(), true);
        $this->assertSame(1, $sum['summary']['partial']);
        $this->assertCount(1, $sum['invoices']);
        $this->assertSame(1500.0, (float) $sum['summary']['total']);

        $link = json_decode($this->withHeaders($h)->get('api/finance/invoice/1/print-link')->getJSON(), true);
        $path = parse_url($link['url'], PHP_URL_PATH) . '?' . parse_url($link['url'], PHP_URL_QUERY);
        $this->get(ltrim(str_replace('/index.php', '', $path), '/'))->assertStatus(200);
    }

    public function testStudentPortal(): void
    {
        $this->db->table('subject_marks')->insert([
            'student_id' => 1, 'subject_id' => 50, 'class_id' => 10, 'section_id' => 100, 'school_id' => 1,
            'year' => '2026-2027', 'marks_json' => json_encode(['الفترة الأولى' => 20, 'النهائي' => 45]),
            'total_obtained' => 65, 'total_possible' => 100, 'comment' => '',
        ]);
        $this->db->table('homeworks')->insert([
            'title' => 'تمارين', 'description' => '', 'timestamp' => strtotime('+1 day'), 'subject_id' => 50,
            'class_id' => 10, 'school' => 1, 'year' => '2026-2027',
        ]);
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'student')];

        $home = json_decode($this->withHeaders($h)->get('api/student/home')->getJSON(), true);
        $this->assertSame('1', $home['card']['qr_payload']);
        $this->assertSame('الخامس', $home['card']['class_name']);
        $this->assertSame(65.0, (float) $home['stats']['average']);
        $this->assertCount(1, $home['homework']);

        $results = json_decode($this->withHeaders($h)->get('api/student/results')->getJSON(), true);
        $this->assertSame(['الفترة الأولى', 'النهائي'], $results['components']);
        $this->assertSame('جيد', $results['grade']);
        $this->assertSame(1, $results['passed_count']);

        $link = json_decode($this->withHeaders($h)->get('api/student/results/print-link')->getJSON(), true);
        $this->assertStringContainsString('student/results/print?sig=', $link['url']);
    }

    public function testTeacherScheduleAndHomework(): void
    {
        $day = strtolower(date('l'));
        $this->db->table('class_routine')->insert([
            'class_id' => 10, 'section_id' => 100, 'subject_id' => 50, 'time_start' => 7, 'time_start_min' => 45,
            'time_end' => 8, 'time_end_min' => 30, 'day' => $day, 'school' => 1, 'year' => '2026-2027', 'am_pm' => 'am',
        ]);
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'teacher')];

        $s = json_decode($this->withHeaders($h)->get('api/teacher/schedule')->getJSON(), true);
        $this->assertCount(1, $s['lessons']);
        $this->assertSame('07:45', $s['lessons'][0]['start']);
        $this->assertSame(2, $s['lessons'][0]['students_count']);

        $this->withHeaders($h)->withBodyFormat('json')->post('api/homework/create', [
            'class_id' => 10, 'subject_id' => 50, 'title' => 'واجب', 'date' => date('Y-m-d', strtotime('+2 days')),
        ])->assertStatus(200);
        // Subject 51 belongs to another teacher
        $this->withHeaders($h)->withBodyFormat('json')->post('api/homework/create', [
            'class_id' => 10, 'subject_id' => 51, 'title' => 'x', 'date' => date('Y-m-d'),
        ])->assertStatus(404);
    }

    public function testSuperAdminOverviewAndSchoolRequests(): void
    {
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'super_admin')];
        $o = json_decode($this->withHeaders($h)->get('api/superadmin/overview')->getJSON(), true);
        $this->assertSame(2, $o['stats']['schools']);
        $this->assertSame(1, $o['pending_school_requests']);

        $this->withHeaders($h)->post('api/superadmin/school-requests/approve/3')->assertStatus(200);
        $this->assertSame('1', (string) $this->db->table('schools')->where('ID', 3)->get()->getRow()->status);

        $admins = json_decode($this->withHeaders($h)->get('api/superadmin/admins')->getJSON(), true);
        $this->assertArrayNotHasKey('password', $admins['admins'][0]);

        $this->withHeaders(['Authorization' => 'Bearer ' . $this->tokenFor(1, 'admin')])->get('api/superadmin/overview')->assertStatus(403);
    }

    public function testExistingAdminEndpointsStillWork(): void
    {
        $h = ['Authorization' => 'Bearer ' . $this->tokenFor(1, 'admin')];

        $dash = json_decode($this->withHeaders($h)->get('api/dashboard')->getJSON(), true);
        $this->assertSame(2, $dash['data']['enrolled_students']);
        $this->assertArrayHasKey('attendance_today', $dash['data']);

        $list = json_decode($this->withHeaders($h)->get('api/students?q=' . urlencode('مريم'))->getJSON(), true);
        $this->assertCount(1, $list['students']);

        $marks = json_decode($this->withHeaders($h)->get('api/academic/marks/list?class_id=10&section_id=100&subject_id=50')->getJSON(), true);
        $this->assertCount(2, $marks['students']);
        $this->withHeaders($h)->get('api/academic/marks/list?class_id=20&section_id=200&subject_id=50')->assertStatus(404);

        $this->withHeaders($h)->withBodyFormat('json')->post('api/academic/marks/save', [
            'class_id' => '10', 'section_id' => '100', 'subject_id' => '50',
            'marks' => [['student_id' => '1', 'scores' => ['النهائي' => '70'], 'total_possible' => '100'], ['student_id' => '3', 'scores' => ['النهائي' => '99']]],
        ])->assertStatus(200);
        $this->assertSame(1, $this->db->table('subject_marks')->countAllResults());

        $this->db->table('registration_requests')->insert(['name' => 'ريم', 'phone' => '0913333333', 'school_id' => 1, 'class_id' => 10, 'sex' => 'female', 'status' => 'pending']);
        $regs = json_decode($this->withHeaders($h)->get('api/registrations')->getJSON(), true);
        $this->assertSame(1, $regs['counts']['pending']);
        $this->withHeaders($h)->post('api/registrations/approve/1')->assertStatus(200);
        $this->withHeaders($h)->post('api/registrations/approve/1')->assertStatus(409);
        $this->assertSame(1, $this->db->table('student')->where('phone', '0913333333')->countAllResults());
    }

    // ------------------------------------------------------------------

    private function tokenFor(int $id, string $role): string
    {
        return (new ApiToken($this->db))->issue($id, $role)['token'];
    }

    private function tables(): array
    {
        return [
            'settings'      => 'settings_id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT, description TEXT',
            'super'         => 'super_id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, username TEXT, password TEXT, email TEXT, phone TEXT',
            'admin'         => 'admin_id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, username TEXT, password TEXT, email TEXT, phone TEXT, school INTEGER, status INTEGER, owner_status INTEGER',
            'teacher'       => 'teacher_id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, email TEXT, phone TEXT, password TEXT, school INTEGER, status INTEGER',
            'student'       => 'student_id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, phone TEXT, sex TEXT, username TEXT, password TEXT, parent_id INTEGER DEFAULT 0, class_id INTEGER, section_id INTEGER, school INTEGER, activate INTEGER, activate_date TEXT, mother TEXT, nationalid TEXT, birthday TEXT, image TEXT',
            'schools'       => 'ID INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, year TEXT, city INTEGER, address TEXT, phone TEXT, email TEXT, manager TEXT, status TEXT',
            'cities'        => 'ID INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT',
            'class'         => 'class_id INTEGER PRIMARY KEY, name TEXT, school INTEGER',
            'section'       => 'section_id INTEGER PRIMARY KEY, name TEXT, class_id INTEGER, school INTEGER',
            'enroll'        => 'enroll_id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER, class_id INTEGER, section_id INTEGER, school INTEGER, year TEXT',
            'attendance'    => 'attendance_id INTEGER PRIMARY KEY AUTOINCREMENT, school INTEGER, timestamp INTEGER, year TEXT, class_id INTEGER, section_id INTEGER, student_id INTEGER, status INTEGER, notes TEXT',
            'subject'       => 'subject_id INTEGER PRIMARY KEY, name TEXT, class_id INTEGER, teacher_id INTEGER, school INTEGER, year TEXT, total_mark REAL, pass_mark REAL, sort INTEGER',
            'subject_marks' => 'id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER, subject_id INTEGER, class_id INTEGER, section_id INTEGER, school_id INTEGER, year TEXT, marks_json TEXT, total_obtained REAL, total_possible REAL, comment TEXT',
            'subject_mark_distribution' => 'id INTEGER PRIMARY KEY AUTOINCREMENT, subject_id INTEGER, name TEXT, max_mark REAL, year TEXT',
            'invoice'       => 'invoice_id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER, title TEXT, description TEXT, amount REAL, amount_paid REAL, due REAL, creation_timestamp INTEGER, status TEXT, year TEXT, school INTEGER',
            'homeworks'     => 'ID INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, description TEXT, timestamp INTEGER, subject_id INTEGER, class_id INTEGER, school INTEGER, year TEXT',
            'class_routine' => 'class_routine_id INTEGER PRIMARY KEY AUTOINCREMENT, class_id INTEGER, section_id INTEGER, subject_id INTEGER, time_start INTEGER, time_end INTEGER, time_start_min INTEGER, time_end_min INTEGER, day TEXT, school INTEGER, year TEXT, am_pm TEXT',
            'registration_requests' => "id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, phone TEXT, school_id INTEGER, class_id INTEGER, sex TEXT, status TEXT DEFAULT 'pending', created_at TEXT",
            'api_token_revocations' => 'jti TEXT PRIMARY KEY, expires_at TEXT, created_at TEXT',
        ];
    }

    private function schema(): array
    {
        $out = [];
        foreach ($this->tables() as $name => $cols) {
            $out[] = "DROP TABLE IF EXISTS {$name}";
            $out[] = "CREATE TABLE {$name} ({$cols})";
        }
        return $out;
    }

    private function seed(): void
    {
        $pw = password_hash('secret1', PASSWORD_DEFAULT);
        $this->db->table('settings')->insertBatch([
            ['type' => 'whatsapp_otp_enabled', 'description' => 'false'],
            ['type' => 'maintenance_mode', 'description' => 'false'],
        ]);
        $this->db->table('super')->insert(['name' => 'Root', 'username' => 'root', 'password' => $pw]);
        $this->db->table('schools')->insertBatch([
            ['name' => 'مدرسة النور', 'year' => '2026-2027', 'status' => '1'],
            ['name' => 'مدرسة أخرى', 'year' => '2026-2027', 'status' => '1'],
            ['name' => 'طلب جديد', 'year' => '2026', 'status' => 'pending'],
        ]);
        $this->db->table('admin')->insertBatch([
            ['name' => 'Admin One', 'username' => 'admin1', 'password' => $pw, 'school' => 1, 'status' => 1, 'phone' => '0910000000', 'email' => 'a@example.com'],
            ['name' => 'Admin Two', 'username' => 'admin2', 'password' => $pw, 'school' => 2, 'status' => 1, 'phone' => '', 'email' => ''],
        ]);
        $this->db->table('teacher')->insertBatch([
            ['name' => 'أ. خالد', 'email' => 't1@example.com', 'phone' => '0920000000', 'password' => $pw, 'school' => 1],
            ['name' => 'أ. هدى', 'email' => 't2@example.com', 'phone' => '0920000001', 'password' => $pw, 'school' => 1],
        ]);
        $this->db->table('class')->insertBatch([
            ['class_id' => 10, 'name' => 'الخامس', 'school' => 1],
            ['class_id' => 20, 'name' => 'الأول', 'school' => 2],
        ]);
        $this->db->table('section')->insertBatch([
            ['section_id' => 100, 'name' => 'أ', 'class_id' => 10, 'school' => 1],
            ['section_id' => 200, 'name' => 'أ', 'class_id' => 20, 'school' => 2],
        ]);
        $this->db->table('student')->insertBatch([
            ['name' => 'مريم', 'username' => 'maryam', 'password' => $pw, 'school' => 1, 'activate' => 1, 'sex' => 'female'],
            ['name' => 'حمزة', 'username' => 'hamza', 'password' => $pw, 'school' => 1, 'activate' => 1, 'sex' => 'male'],
            ['name' => 'عمر', 'username' => 'omar', 'password' => $pw, 'school' => 2, 'activate' => 1, 'sex' => 'male'],
        ]);
        $this->db->table('enroll')->insertBatch([
            ['student_id' => 1, 'class_id' => 10, 'section_id' => 100, 'school' => 1, 'year' => '2026-2027'],
            ['student_id' => 2, 'class_id' => 10, 'section_id' => 100, 'school' => 1, 'year' => '2026-2027'],
            ['student_id' => 3, 'class_id' => 20, 'section_id' => 200, 'school' => 2, 'year' => '2026-2027'],
        ]);
        $this->db->table('subject')->insertBatch([
            ['subject_id' => 50, 'name' => 'الرياضيات', 'class_id' => 10, 'teacher_id' => 1, 'school' => 1, 'total_mark' => 100, 'pass_mark' => 50, 'sort' => 1],
            ['subject_id' => 51, 'name' => 'العلوم', 'class_id' => 10, 'teacher_id' => 2, 'school' => 1, 'total_mark' => 100, 'pass_mark' => 50, 'sort' => 2],
        ]);
        $this->db->table('invoice')->insertBatch([
            ['student_id' => 1, 'title' => 'رسوم', 'amount' => 1000, 'amount_paid' => 400, 'due' => 600, 'year' => '2026-2027', 'school' => 1, 'creation_timestamp' => time()],
            ['student_id' => 2, 'title' => 'رسوم', 'amount' => 500, 'amount_paid' => 500, 'due' => 0, 'year' => '2026-2027', 'school' => 1, 'creation_timestamp' => time()],
        ]);
    }
}
