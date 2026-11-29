import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Thrown for every failed v1 call. [message] is Arabic text from the server.
class ApiError implements Exception {
  final int status;
  final String code;
  final String message;
  final List<String> details;
  ApiError(this.status, this.code, this.message, [this.details = const []]);

  @override
  String toString() => message;
}

/// Client for the live site's mobile API (CodeIgniter 3, `https://sela-plus.ly/api/v1/`).
///
/// Success is HTTP 200 with the JSON object itself; errors are
/// `{"error": {"code", "message", "details"?}}`. Access tokens are refreshed
/// once on a 401 using the stored refresh token.
class ApiV1 {
  static const String base = 'https://sela-plus.ly/api/v1/';
  static const _accessKey = 'v1_access';
  static const _refreshKey = 'v1_refresh';
  static const _offline = 'تعذر الاتصال بالخادم. تحقق من الإنترنت.';

  static String _cachedAccess = '';

  static Future<String> _access() async {
    _cachedAccess = (await SharedPreferences.getInstance()).getString(_accessKey) ?? '';
    return _cachedAccess;
  }

  /// Loads the saved token so pictures can be requested synchronously (call once at start-up).
  static Future<void> init() async => _access();

  /// Whether a v1 session is saved on this device.
  static Future<bool> hasSession() async => (await _access()).isNotEmpty;

  /// Headers for `Image.network` of a protected file, from the last known token.
  static Map<String, String> get imageHeaders => {'Authorization': 'Bearer $_cachedAccess'};

  /// The private photo of a person (`student`, `admin`, `teacher`).
  static String personPhoto(String type, dynamic id) => url('files/person/$type/$id').toString();

  /// The site sends `{access_token, refresh_token, ...}`; `access`/`refresh` are accepted too.
  static Future<void> saveTokens(Map tokens) async {
    final prefs = await SharedPreferences.getInstance();
    final access = tokens['access_token'] ?? tokens['access'];
    final refresh = tokens['refresh_token'] ?? tokens['refresh'];
    if (access != null && access.toString().isNotEmpty) {
      _cachedAccess = access.toString();
      await prefs.setString(_accessKey, _cachedAccess);
    }
    if (refresh != null && refresh.toString().isNotEmpty) await prefs.setString(_refreshKey, refresh.toString());
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _cachedAccess = '';
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
  }

  /// Absolute URL for a relative path such as `files/news/abc`.
  static Uri url(String path) => Uri.parse(path.startsWith('http') ? path : '$base$path');

  /// Headers for fetching a protected file (news pictures, photos).
  static Future<Map<String, String>> authHeaders() async => {'Authorization': 'Bearer ${await _access()}'};

  static Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);
  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) => _send('POST', path, body: body ?? {});
  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) => _send('PUT', path, body: body);
  static Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// Multipart POST (news pictures). [files] maps field name to a path on the device.
  static Future<Map<String, dynamic>> upload(String path, Map<String, String> fields, Map<String, String> files) async {
    Future<http.Response> once() async {
      final req = http.MultipartRequest('POST', url(path));
      req.headers.addAll({'Accept': 'application/json', ...await authHeaders()});
      req.fields.addAll(fields);
      for (final f in files.entries) {
        req.files.add(await http.MultipartFile.fromPath(f.key, f.value));
      }
      return http.Response.fromStream(await req.send());
    }

    return _withRefresh(once);
  }

  static Future<Map<String, dynamic>> _send(String method, String path,
      {Map<String, dynamic>? body, Map<String, String>? query}) {
    Future<http.Response> once() async {
      var uri = url(path);
      if (query != null && query.isNotEmpty) uri = uri.replace(queryParameters: query);
      final req = http.Request(method, uri);
      req.headers.addAll({'Accept': 'application/json', ...await authHeaders()});
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(body);
      }
      return http.Response.fromStream(await req.send());
    }

    return _withRefresh(once);
  }

  static Future<Map<String, dynamic>> _withRefresh(Future<http.Response> Function() call) async {
    http.Response res;
    try {
      res = await call();
      if (res.statusCode == 401 && await _refresh()) res = await call();
    } catch (_) {
      throw ApiError(0, 'offline', _offline);
    }
    return _decode(res);
  }

  static Map<String, dynamic> _decode(http.Response res) {
    dynamic json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    if (res.statusCode == 200 && json is Map<String, dynamic>) return json;
    final err = json is Map && json['error'] is Map ? json['error'] as Map : const {};
    throw ApiError(
      res.statusCode,
      err['code']?.toString() ?? 'http_${res.statusCode}',
      err['message']?.toString() ?? 'حدث خطأ غير متوقع. حاول مرة أخرى.',
      [for (final d in (err['details'] as List? ?? const [])) d.toString()],
    );
  }

  static Future<bool> _refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final refresh = prefs.getString(_refreshKey);
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final res = await http.post(url('auth/refresh'),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({'refresh_token': refresh}));
      if (res.statusCode != 200) return false;
      final json = jsonDecode(utf8.decode(res.bodyBytes));
      if (json is Map && json['tokens'] is Map) {
        await saveTokens(json['tokens'] as Map);
        return true;
      }
    } catch (_) {}
    return false;
  }
}

/// Reads a number that the API may send as int, double or string.
double toNum(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0;

/// 1500 -> "1,500"; keeps two decimals only when there are any.
String money(num v) {
  final whole = v.truncate();
  final s = whole.abs().toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  final frac = (v - whole).abs();
  final out = frac > 0.004 ? '$s.${(frac * 100).round().toString().padLeft(2, '0')}' : s;
  return v < 0 ? '-$out' : out;
}

/// List of maps from a JSON field, ignoring anything that is not a map.
List<Map<String, dynamic>> listOf(dynamic v) =>
    [for (final x in (v is List ? v : const [])) if (x is Map) Map<String, dynamic>.from(x)];

/// The id of a list item, whichever key the API used (`id`, `class_id`, `student_id`...).
int? idOf(Map<String, dynamic> m, [String? kind]) {
  final v = m['id'] ?? (kind == null ? null : m['${kind}_id']);
  return int.tryParse(v?.toString() ?? '');
}

/// The display name of a list item (`name` or `title`).
String nameOf(dynamic m) => m is Map ? (m['name'] ?? m['title'] ?? m['label'] ?? '').toString() : (m?.toString() ?? '');
