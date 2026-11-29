import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_v1.dart';

/// The app's data layer, backed by the live site's mobile API (`https://sela-plus.ly/api/v1/`, CodeIgniter 3).
///
/// Every method keeps the shape the screens were written for: `{'status': 'success', ...}` or
/// `{'status': 'error', 'message': '...'}`. The v1 responses are translated here, so the screens
/// don't need to know the API's field names.
class ApiService {
  /// Base address of the API (used for building file links).
  static const String baseUrl = 'https://sela-plus.ly/api/v1';

  static Future<String> getBaseUrl() async => baseUrl;

  static Map<String, dynamic> _error(Object e, String fallback) =>
      {'status': 'error', 'message': e is ApiError ? e.message : fallback};

  static Map<String, dynamic> _ok([Map<String, dynamic> extra = const {}]) => {'status': 'success', ...extra};

  static int _int(dynamic v) => int.tryParse(v?.toString() ?? '') ?? 0;

  // ------------------------------------------------------------------ session

  /// The roles the app knows: super_admin, admin, student.
  static String _role(String type) => type == 'super' ? 'super_admin' : type;

  static Future<void> _saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    final school = user['school'] is Map ? user['school'] as Map : const {};
    await prefs.setInt('user_id', _int(user['id']));
    await prefs.setString('role', _role(user['type']?.toString() ?? ''));
    await prefs.setString('name', user['name']?.toString() ?? '');
    await prefs.setString('phone', user['phone']?.toString() ?? '');
    await prefs.setInt('school_id', _int(school['id']));
    await prefs.setString('school_name', school['name']?.toString() ?? '');
    if (user['class'] is Map) await prefs.setString('class_name', nameOf(user['class']));
    if (user['section'] is Map) await prefs.setString('section_name', nameOf(user['section']));
    if (user['year'] != null) await prefs.setString('year', user['year'].toString());
    // The splash/login screens check this key to know someone is signed in.
    await prefs.setString('api_token', 'v1');
  }

  /// Sign in. The live site has no OTP step, so this either succeeds or returns an error.
  static Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final res = await ApiV1.post('auth/login', {
        'username': username.trim(),
        'password': password,
        'device': {'name': 'Sela app', 'platform': Platform.operatingSystem, 'app_version': '1.0.0'},
      });
      final user = res['user'] is Map ? Map<String, dynamic>.from(res['user']) : <String, dynamic>{};
      final type = user['type']?.toString() ?? '';
      if (type == 'teacher') {
        // The app has no teacher screens; sign the session out again.
        await ApiV1.saveTokens(res['tokens'] as Map);
        try {
          await ApiV1.post('auth/logout');
        } catch (_) {}
        await ApiV1.clearTokens();
        return {'status': 'error', 'message': 'حسابات المعلمين غير مدعومة في التطبيق. استخدم موقع صلة.'};
      }
      await ApiV1.saveTokens(res['tokens'] is Map ? res['tokens'] as Map : const {});
      if (!await ApiV1.hasSession()) {
        return {'status': 'error', 'message': 'تعذر بدء الجلسة. حاول مرة أخرى.'};
      }
      await _saveUser(user);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('username', username.trim());
      return {'status': 'success', 'user': user};
    } catch (e) {
      return _error(e, 'تعذر الاتصال بالخادم. تحقق من الإنترنت.');
    }
  }

  /// Kept for older screens; the live site signs in without OTP.
  static Future<Map<String, dynamic>> sendOtp(String tempToken, String method) async =>
      {'status': 'error', 'message': 'رمز التحقق غير مستخدم في هذا الإصدار.'};

  static Future<Map<String, dynamic>> verifyOtp(String otpToken, String code) async =>
      {'status': 'error', 'message': 'رمز التحقق غير مستخدم في هذا الإصدار.'};

  static Future<void> logout() async {
    try {
      await ApiV1.post('auth/logout');
    } catch (_) {}
    await ApiV1.clearTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ---------------------------------------------------------------- dashboard

  static Future<Map<String, dynamic>> getDashboard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString('role') == 'super_admin') {
        final d = await ApiV1.get('super/dashboard');
        return _ok({
          'data': {
            'total_schools': d['schools_count'] ?? 0,
            'total_cities': d['cities_count'] ?? 0,
            'total_students': d['students_count'] ?? 0,
            'total_admins': d['admins_count'] ?? 0,
            'pending_registrations': 0,
            'raw': d,
          }
        });
      }
      final d = await ApiV1.get('admin/dashboard');
      final today = d['attendance_today'] is Map ? d['attendance_today'] as Map : const {};
      final total = _int(today['total']);
      final present = _int(today['present']) + _int(today['late']);
      return _ok({
        'data': {
          'total_students': d['student_count'] ?? 0,
          'total_classes': d['class_count'] ?? 0,
          'total_teachers': d['teacher_count'] ?? 0,
          'total_subjects': d['subject_count'] ?? 0,
          'pending_registrations': 0,
          'attendance_today': d['attendance_today'],
          'attendance_today_percent': total > 0 ? '${(present * 100 / total).round()}%' : '--',
          'fees': d['fees'],
          'currency': d['currency'],
          'raw': d,
        }
      });
    } catch (e) {
      return _error(e, 'فشل تحميل بيانات لوحة التحكم');
    }
  }

  // ----------------------------------------------------------------- students

  /// Section of each student from the last list, so attendance can be saved per section.
  static final Map<int, int> _sectionOf = {};

  static Map<String, dynamic> _student(Map<String, dynamic> s) {
    final cls = s['class'] is Map ? s['class'] as Map : const {};
    final sec = s['section'] is Map ? s['section'] as Map : const {};
    return {
      ...s,
      'student_id': s['id'],
      'name': s['name'] ?? '',
      'phone': s['phone'] ?? '',
      'sex': s['gender'] ?? 'male',
      'class_id': cls['id'] ?? 0,
      'class_name': cls['name'] ?? '',
      'section_id': sec['id'] ?? 0,
      'section_name': sec['name'] ?? '',
      // The old app used activate = 1 for active.
      'activate': s['active'] == false ? 0 : 1,
    };
  }

  static Future<List<Map<String, dynamic>>> _classes() async {
    final res = await ApiV1.get('admin/classes');
    return [
      for (final c in listOf(res['classes'])) {...c, 'class_id': c['id'], 'name': c['name'] ?? ''}
    ];
  }

  static Future<Map<String, dynamic>> getStudents() async {
    try {
      final r = await Future.wait([ApiV1.get('admin/students'), _classes()]);
      final students = [for (final s in listOf((r[0] as Map)['students'])) _student(s)];
      final classes = r[1] as List<Map<String, dynamic>>;
      final sections = <int, Map<String, dynamic>>{};
      _sectionOf.clear();
      for (final s in students) {
        final sid = _int(s['section_id']);
        _sectionOf[_int(s['student_id'])] = sid;
        if (sid > 0) {
          sections[sid] = {'section_id': sid, 'id': sid, 'name': s['section_name'], 'class_id': s['class_id']};
        }
      }
      return _ok({'students': students, 'classes': classes, 'sections': sections.values.toList()});
    } catch (e) {
      return _error(e, 'تعذر تحميل قائمة الطلاب');
    }
  }

  /// Adds a student. The live site also needs the mother's name and a first password.
  static Future<Map<String, dynamic>> createStudent(String name, String phone, String sex, int classId,
      {String mother = '', String password = '', int sectionId = 0}) async {
    try {
      final res = await ApiV1.post('admin/students', {
        'name': name,
        'mother': mother,
        'sex': sex,
        'phone': phone,
        'password': password,
        'class_id': classId,
        if (sectionId > 0) 'section_id': sectionId,
      });
      return _ok({'message': 'تمت إضافة الطالب', 'student': res['student']});
    } catch (e) {
      return _error(e, 'فشل إضافة الطالب');
    }
  }

  /// Edits a student's details. Moving to another class is done on the website (promotion).
  static Future<Map<String, dynamic>> editStudent(int studentId, String name, String phone, String sex, int classId,
      {String? mother}) async {
    try {
      var motherName = mother;
      String nationalId = '';
      final current = await ApiV1.get('admin/students/$studentId');
      if (current['student'] is Map) {
        motherName ??= current['student']['mother']?.toString() ?? '';
        nationalId = current['student']['nationalid']?.toString() ?? '';
      }
      await ApiV1.put('admin/students/$studentId', {
        'name': name,
        'mother': motherName ?? '',
        'sex': sex,
        'phone': phone,
        'nationalid': nationalId,
      });
      return _ok({'message': 'تم تحديث بيانات الطالب'});
    } catch (e) {
      return _error(e, 'فشل تحديث بيانات الطالب');
    }
  }

  /// Withdraws the student (the website never removes students for good).
  static Future<Map<String, dynamic>> deleteStudent(int studentId) async {
    try {
      await ApiV1.delete('admin/students/$studentId');
      return _ok({'message': 'تم سحب الطالب وإيقاف حسابه'});
    } catch (e) {
      return _error(e, 'فشل حذف الطالب');
    }
  }

  /// A student's card: for an admin (QR scan) any student of the school, for a student their own.
  static Future<Map<String, dynamic>> identifyStudent(int studentId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> s;
      if (prefs.getString('role') == 'student') {
        final me = await ApiV1.get('me');
        s = me['user'] is Map ? Map<String, dynamic>.from(me['user']) : {};
      } else {
        final res = await ApiV1.get('admin/students/$studentId');
        s = res['student'] is Map ? Map<String, dynamic>.from(res['student']) : {};
      }
      final student = {
        ...s,
        'id': s['id'],
        'name': s['name'] ?? '',
        'phone': s['phone'] ?? '',
        'mother': s['mother'] ?? '',
        'nationalid': s['nationalid'] ?? '',
        'birthday': s['birthday'] ?? '',
        'class_name': [nameOf(s['class']), nameOf(s['section'])].where((x) => x.isNotEmpty).join(' · '),
        'school_name': s['school'] is Map ? nameOf(s['school']) : (prefs.getString('school_name') ?? ''),
        'parent_name': s['mother'] ?? '',
      };
      return _ok({
        'data': {'student': student, 'attendance': const []}
      });
    } catch (e) {
      return _error(e, 'فشل التعرف على الطالب');
    }
  }

  static Future<Map<String, dynamic>> uploadStudentPhoto(int studentId, String filePath) async {
    try {
      final res = await ApiV1.upload('admin/students/$studentId/photo', {}, {'photo': filePath});
      return _ok({'message': 'تم حفظ الصورة بنجاح', 'image_url': res['photo_url'] ?? ''});
    } catch (e) {
      return _error(e, 'فشل تحميل الصورة');
    }
  }

  // ----------------------------------------------------------------- subjects

  static Future<Map<String, dynamic>> getSubjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString('role') == 'student') {
        final className = prefs.getString('class_name') ?? '';
        final res = await ApiV1.get('student/marks');
        final exams = listOf(res['exams']);
        final subjects = <Map<String, dynamic>>[];
        if (exams.isNotEmpty) {
          for (final s in listOf(exams.first['subjects'])) {
            subjects.add({'name': s['name'], 'class_id': 0, 'class_name': className, 'total_mark': s['max'], 'pass_mark': '--'});
          }
        } else {
          final t = await ApiV1.get('student/timetable');
          final names = <String>{for (final p in listOf(t['periods'])) p['subject']?.toString() ?? ''}..remove('');
          for (final n in names) {
            subjects.add({'name': n, 'class_id': 0, 'class_name': className});
          }
        }
        return _ok({'subjects': subjects, 'classes': const []});
      }
      final classes = await _classes();
      final lists = await Future.wait([
        for (final c in classes) ApiV1.get('admin/subjects', query: {'class_id': '${c['id']}'}),
      ]);
      final subjects = <Map<String, dynamic>>[];
      for (var i = 0; i < classes.length; i++) {
        for (final s in listOf(lists[i]['subjects'])) {
          final total = toNum(s['la1']) + toNum(s['la2']);
          subjects.add({
            ...s,
            'subject_id': s['id'],
            'class_id': classes[i]['id'],
            'class_name': classes[i]['name'],
            'total_mark': total > 0 ? money(total) : '--',
            'pass_mark': total > 0 ? money(total / 2) : '--',
          });
        }
      }
      return _ok({'subjects': subjects, 'classes': classes});
    } catch (e) {
      return _error(e, 'تعذر تحميل قائمة المواد الدراسية');
    }
  }

  // --------------------------------------------------------------- attendance

  /// Saves a day's register. [records] maps student id to 1 present, 2 absent, 3 late.
  /// The live site stores registers per class section, so the students are grouped by section.
  static Future<Map<String, dynamic>> saveAttendance(int classId, String date, Map<int, int> records) async {
    const codes = {1: 'present', 2: 'absent', 3: 'late'};
    try {
      final bySection = <int, List<Map<String, dynamic>>>{};
      records.forEach((studentId, status) {
        bySection.putIfAbsent(_sectionOf[studentId] ?? 0, () => []).add({
          'student_id': studentId,
          'status': codes[status] ?? 'present',
        });
      });
      var saved = 0;
      for (final entry in bySection.entries) {
        final res = await ApiV1.put('admin/attendance', {
          'class_id': classId,
          'section_id': entry.key,
          'date': date,
          'entries': entry.value,
        });
        saved += _int(res['saved']);
      }
      return _ok({'message': 'تم حفظ الحضور ($saved طالب)'});
    } catch (e) {
      return _error(e, 'فشل حفظ سجل الغياب');
    }
  }

  // ---------------------------------------------------------------- finance

  /// Every invoice of this year in the school, newest first, in the shape the finance screen reads.
  static Future<Map<String, dynamic>> getInvoices() async {
    try {
      final classes = await _classes();
      final lists = await Future.wait([
        for (final c in classes) ApiV1.get('admin/invoices', query: {'class_id': '${c['id']}'}),
      ]);
      final invoices = <Map<String, dynamic>>[];
      for (final l in lists) {
        for (final s in listOf(l['students'])) {
          for (final inv in listOf(s['invoices'])) {
            final ts = DateTime.tryParse(inv['date']?.toString() ?? '');
            invoices.add({
              ...inv,
              'invoice_id': inv['id'],
              'student_id': s['student_id'],
              'student_name': s['name'],
              'class_name': l['class_name'],
              'title': _instalmentTitle(inv['title']),
              'amount': inv['amount'],
              'amount_paid': inv['paid'],
              'due': inv['due'],
              'year': l['year'],
              'creation_timestamp': ts == null ? null : ts.millisecondsSinceEpoch ~/ 1000,
            });
          }
        }
      }
      invoices.sort((a, b) => (b['date'] ?? '').toString().compareTo((a['date'] ?? '').toString()));
      return _ok({'invoices': invoices});
    } catch (e) {
      return _error(e, 'فشل تحميل قائمة الفواتير والمدفوعات');
    }
  }

  static String _instalmentTitle(dynamic t) {
    switch (t?.toString()) {
      case '1':
        return 'القسط الأول';
      case '2':
        return 'القسط الثاني';
      default:
        return t?.toString() ?? '';
    }
  }

  /// One payment's receipt (admin).
  static Future<Map<String, dynamic>> getReceipt(dynamic invoiceId) async {
    try {
      final res = await ApiV1.get('admin/payments/$invoiceId/receipt');
      return _ok({'receipt': res['receipt']});
    } catch (e) {
      return _error(e, 'تعذر تحميل الإيصال');
    }
  }

  // ------------------------------------------------------------------ profile

  static Future<Map<String, dynamic>> getProfile() async {
    try {
      final res = await ApiV1.get('me');
      final u = res['user'] is Map ? Map<String, dynamic>.from(res['user']) : <String, dynamic>{};
      final prefs = await SharedPreferences.getInstance();
      return _ok({
        'user': {
          ...u,
          'username': prefs.getString('username') ?? '',
          'email': '',
          'role': _role(u['type']?.toString() ?? ''),
          'school_name': u['school'] is Map ? nameOf(u['school']) : '',
        }
      });
    } catch (e) {
      return _error(e, 'فشل تحميل الملف الشخصي');
    }
  }

  /// Saves the name, and the password when `password` and `current_password` are given.
  static Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    try {
      final name = data['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        await ApiV1.post('me/name', {'name': name});
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('name', name);
      }
      final password = data['password']?.toString() ?? '';
      if (password.isNotEmpty) {
        await ApiV1.post('me/password', {
          'current_password': data['current_password']?.toString() ?? '',
          'new_password': password,
        });
      }
      return _ok({'message': 'تم تحديث الملف الشخصي بنجاح'});
    } catch (e) {
      return _error(e, 'فشل تحديث الملف الشخصي');
    }
  }

  // ------------------------------------------------------------ registrations

  // The live site has no sign-up requests queue (students are added by the school), so these are empty.
  static Future<Map<String, dynamic>> getRegistrations() async => _ok({'requests': const []});

  static Future<Map<String, dynamic>> approveRegistration(int id) async =>
      {'status': 'error', 'message': 'طلبات التسجيل غير متاحة في هذا الإصدار.'};

  static Future<Map<String, dynamic>> rejectRegistration(int id) async =>
      {'status': 'error', 'message': 'طلبات التسجيل غير متاحة في هذا الإصدار.'};

  // ------------------------------------------------------------- super admin

  static Future<Map<String, dynamic>> getCities() async {
    try {
      final res = await ApiV1.get('super/cities');
      return _ok({'cities': listOf(res['cities'])});
    } catch (e) {
      return _error(e, 'فشل تحميل قائمة المدن');
    }
  }

  static Future<Map<String, dynamic>> createCity(String name) async {
    try {
      await ApiV1.post('super/cities', {'name': name});
      return _ok({'message': 'تمت إضافة المدينة'});
    } catch (e) {
      return _error(e, 'فشل إضافة المدينة');
    }
  }

  static Future<Map<String, dynamic>> updateCity(int id, String name) async {
    try {
      await ApiV1.put('super/cities/$id', {'name': name});
      return _ok({'message': 'تم تعديل المدينة'});
    } catch (e) {
      return _error(e, 'فشل تحديث المدينة');
    }
  }

  static Future<Map<String, dynamic>> deleteCity(int id) async {
    try {
      await ApiV1.delete('super/cities/$id');
      return _ok({'message': 'تم حذف المدينة'});
    } catch (e) {
      return _error(e, 'فشل حذف المدينة');
    }
  }

  static Future<Map<String, dynamic>> getSchools() async {
    try {
      final res = await ApiV1.get('super/schools');
      return _ok({'schools': listOf(res['schools']), 'years': res['years'] ?? const []});
    } catch (e) {
      return _error(e, 'فشل تحميل قائمة المدارس');
    }
  }

  static Map<String, dynamic> _schoolBody(String name, int? city, String address, String email, String year,
          String manager, String examsManager) =>
      {
        'name': name,
        'city': city ?? 0,
        'address': address,
        'email': email,
        'year': year,
        'manager': manager,
        'exams_manager': examsManager,
      };

  static Future<Map<String, dynamic>> createSchool({
    required String name,
    required int? city,
    required String address,
    required String email,
    required String year,
    required String manager,
    required String examsManager,
  }) async {
    try {
      await ApiV1.post('super/schools', _schoolBody(name, city, address, email, year, manager, examsManager));
      return _ok({'message': 'تمت إضافة المدرسة'});
    } catch (e) {
      return _error(e, 'فشل إضافة المدرسة');
    }
  }

  static Future<Map<String, dynamic>> updateSchool({
    required int id,
    required String name,
    required int? city,
    required String address,
    required String email,
    required String year,
    required String manager,
    required String examsManager,
  }) async {
    try {
      await ApiV1.put('super/schools/$id', _schoolBody(name, city, address, email, year, manager, examsManager));
      return _ok({'message': 'تم تحديث المدرسة'});
    } catch (e) {
      return _error(e, 'فشل تحديث المدرسة');
    }
  }

  static Future<Map<String, dynamic>> deleteSchool(int id) async {
    try {
      await ApiV1.delete('super/schools/$id');
      return _ok({'message': 'تم حذف المدرسة'});
    } catch (e) {
      return _error(e, 'فشل حذف المدرسة');
    }
  }

  static Future<Map<String, dynamic>> getAdmins() async {
    try {
      final res = await ApiV1.get('super/admins');
      return _ok({'admins': listOf(res['admins'])});
    } catch (e) {
      return _error(e, 'فشل تحميل قائمة المسؤولين');
    }
  }

  static Future<Map<String, dynamic>> createAdmin({
    required String name,
    required int? school,
    required String username,
    required String password,
    required String phone,
    required String email,
  }) async {
    try {
      await ApiV1.post('super/admins', {
        'name': name,
        'school': school ?? 0,
        'username': username,
        'password': password,
        'phone': phone,
      });
      return _ok({'message': 'تمت إضافة المسؤول'});
    } catch (e) {
      return _error(e, 'فشل إضافة المسؤول');
    }
  }

  static Future<Map<String, dynamic>> updateAdmin({
    required int id,
    required String name,
    required int? school,
    required String username,
    String? password,
    required String phone,
    required String email,
  }) async {
    try {
      await ApiV1.put('super/admins/$id', {
        'name': name,
        'username': username,
        'phone': phone,
        if (password != null && password.isNotEmpty) 'password': password,
      });
      return _ok({'message': 'تم تحديث المسؤول'});
    } catch (e) {
      return _error(e, 'فشل تحديث المسؤول');
    }
  }

  static Future<Map<String, dynamic>> deleteAdmin(int id) async {
    try {
      await ApiV1.delete('super/admins/$id');
      return _ok({'message': 'تم حذف المسؤول'});
    } catch (e) {
      return _error(e, 'فشل حذف المسؤول');
    }
  }
}
