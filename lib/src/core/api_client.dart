// ignore_for_file: prefer_initializing_formals, use_super_parameters

import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'token_store.dart';

class ApiClient {
  ApiClient({required String baseUrl, required TokenStore tokenStore, Dio? dio})
    : _tokenStore = tokenStore,
      dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: _httpsOnly(baseUrl),
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 20),
              headers: const {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ),
          ) {
    if (dio != null) {
      dio.options.baseUrl = _httpsOnly(baseUrl);
    }
    this.dio.interceptors.add(_AuthInterceptor(this));
  }

  final Dio dio;
  final TokenStore _tokenStore;
  Future<AuthTokens?>? _refreshing;

  /// The app uses one API client per session; screens without a controller
  /// (avatars) read it from here.
  static ApiClient? shared;

  final Map<String, Uint8List> _photoBytes = {};
  final Map<String, Future<Uint8List>> _photoFutures = {};

  /// Loads a private photo (a path relative to the base URL) with the app's
  /// bearer token, cached in memory so list rows do not refetch each build.
  Future<Uint8List> fetchPhoto(String relative) {
    return _photoFutures.putIfAbsent(relative, () async {
      try {
        final response = await dio.get<List<int>>(
          relative,
          options: Options(responseType: ResponseType.bytes),
        );
        final bytes = Uint8List.fromList(response.data ?? const []);
        _photoBytes[relative] = bytes;
        return bytes;
      } catch (_) {
        _photoFutures.remove(relative);
        rethrow;
      }
    });
  }

  /// Drops the cached bytes (after a photo upload, force the avatar to reload).
  void forgetPhoto(String relative) {
    _photoBytes.remove(relative);
    _photoFutures.remove(relative);
  }

  Future<String> updateName(String name) async {
    final data = await postMap('me/name', data: {'name': name});
    return data['name']?.toString() ?? name;
  }

  Future<String> updatePhoto(Uint8List bytes) async {
    final form = FormData.fromMap({
      'photo': MultipartFile.fromBytes(bytes, filename: 'photo.jpg'),
    });
    final response = await dio.post<Map<String, dynamic>>('me/photo', data: form);
    final data = _expectMap(response.data);
    return data['photo_url']?.toString() ?? '';
  }

  Future<List<DeviceSession>> devices() async {
    final data = await getMap('me/devices');
    final list = data['devices'];
    if (list is! List) {
      return const [];
    }
    return list
        .whereType<Map>()
        .map((row) => DeviceSession.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> revokeDevice(int sessionId) async {
    await postMap('me/devices/$sessionId/revoke');
  }

  static String _httpsOnly(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    if (uri.scheme != 'https') {
      throw ArgumentError('API base URL must use HTTPS.');
    }
    return baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
  }

  Future<AuthSession> login({
    required String username,
    required String password,
    required String deviceName,
    required String platform,
    required String appVersion,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      'auth/login',
      data: {
        'username': username,
        'password': password,
        'device': {
          'name': deviceName,
          'platform': platform,
          'app_version': appVersion,
        },
      },
      options: Options(extra: {'skipAuth': true}),
    );
    final data = _expectMap(response.data);
    final tokens = AuthTokens.fromJson(_expectMap(data['tokens']));
    await _tokenStore.save(tokens);
    return AuthSession(
      tokens: tokens,
      user: ApiUser.fromJson(_expectMap(data['user'])),
    );
  }

  Future<void> logout() async {
    try {
      await dio.post<Map<String, dynamic>>('auth/logout');
    } on ApiException {
      // Local sign-out must still wipe encrypted tokens.
    }
  }

  Future<ApiUser> me() async {
    final response = await getMap('me');
    return ApiUser.fromJson(_expectMap(response['user']));
  }

  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      path,
      queryParameters: queryParameters,
    );
    return _expectMap(response.data);
  }

  Future<Map<String, dynamic>> postMap(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(path, data: data);
    return _expectMap(response.data);
  }

  Future<Map<String, dynamic>> putMap(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final response = await dio.put<Map<String, dynamic>>(path, data: data);
    return _expectMap(response.data);
  }

  Future<Map<String, dynamic>> deleteMap(String path) async {
    final response = await dio.delete<Map<String, dynamic>>(path);
    return _expectMap(response.data);
  }

  Future<AuthTokens?> refreshToken() {
    _refreshing ??= _refreshTokenOnce().whenComplete(() {
      _refreshing = null;
    });
    return _refreshing!;
  }

  Future<AuthTokens?> _refreshTokenOnce() async {
    final tokens = await _tokenStore.read();
    if (tokens == null) {
      return null;
    }
    try {
      final response = await dio.post<Map<String, dynamic>>(
        'auth/refresh',
        data: {'refresh_token': tokens.refreshToken},
        options: Options(extra: {'skipAuth': true, 'skipErrorMapping': true}),
      );
      final data = _expectMap(response.data);
      final refreshed = AuthTokens.fromJson(_expectMap(data['tokens']));
      await _tokenStore.save(refreshed);
      return refreshed;
    } on DioException catch (e) {
      final code = _errorCode(e.response?.data);
      if (code == 'invalid_refresh' ||
          code == 'session_revoked' ||
          code == 'account_disabled') {
        await _tokenStore.clear();
      }
      return null;
    }
  }

  static Map<String, dynamic> _expectMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    throw ApiException('bad_response', 'استجابة غير صالحة.');
  }

  static String? _errorCode(Object? data) {
    if (data is Map && data['error'] is Map) {
      return (data['error'] as Map)['code']?.toString();
    }
    return null;
  }
}

class _AuthInterceptor extends QueuedInterceptor {
  _AuthInterceptor(this._client);

  final ApiClient _client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['skipAuth'] == true) {
      handler.next(options);
      return;
    }
    final tokens = await _client._tokenStore.read();
    if (tokens != null) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.requestOptions.extra['skipErrorMapping'] == true) {
      handler.next(err);
      return;
    }
    if (err.response?.statusCode == 401 &&
        err.requestOptions.extra['retried'] != true &&
        err.requestOptions.extra['skipAuth'] != true) {
      final tokens = await _client.refreshToken();
      if (tokens != null) {
        final retryOptions = err.requestOptions;
        retryOptions.extra['retried'] = true;
        retryOptions.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
        try {
          final response = await _client.dio.fetch<dynamic>(retryOptions);
          handler.resolve(response);
          return;
        } on DioException catch (retryError) {
          handler.next(retryError);
          return;
        }
      }
    }
    handler.reject(_mapError(err));
  }

  DioException _mapError(DioException err) {
    final data = err.response?.data;
    if (data is Map && data['error'] is Map) {
      final error = data['error'] as Map;
      return ApiException(
        error['code']?.toString() ?? 'server_error',
        error['message']?.toString() ?? 'حدث خطأ غير متوقع.',
        requestOptions: err.requestOptions,
        response: err.response,
      );
    }
    return ApiException(
      'network_error',
      'تعذر الاتصال بالخادم.',
      requestOptions: err.requestOptions,
      response: err.response,
    );
  }
}

class AuthSession {
  const AuthSession({required this.tokens, required this.user});

  final AuthTokens tokens;
  final ApiUser user;
}

class ApiUser {
  const ApiUser({
    required this.id,
    required this.type,
    required this.name,
    required this.schoolName,
    this.year,
    this.className,
    this.sectionName,
    this.phone,
    this.gender,
    this.photoUrl,
  });

  final int id;
  final String type;
  final String name;
  final String schoolName;
  final String? year;
  final String? className;
  final String? sectionName;
  final String? phone;
  final String? gender;
  final String? photoUrl;

  factory ApiUser.fromJson(Map<String, dynamic> json) {
    final school = json['school'] is Map ? json['school'] as Map : const {};
    final klass = json['class'] is Map ? json['class'] as Map : const {};
    final section = json['section'] is Map ? json['section'] as Map : const {};
    return ApiUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      schoolName: school['name']?.toString() ?? '',
      year: json['year']?.toString(),
      className: klass['name']?.toString(),
      sectionName: section['name']?.toString(),
      phone: json['phone']?.toString(),
      gender: json['gender']?.toString(),
      photoUrl: json['photo_url']?.toString(),
    );
  }
}

class ApiException extends DioException {
  ApiException(
    this.code,
    this.apiMessage, {
    RequestOptions? requestOptions,
    Response<dynamic>? response,
  }) : super(
         requestOptions: requestOptions ?? RequestOptions(),
         response: response,
         message: apiMessage,
       );

  final String code;
  final String apiMessage;
}

class DeviceSession {
  const DeviceSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.appVersion,
    required this.ip,
    required this.createdAt,
    required this.lastUsedAt,
    required this.current,
  });

  final int id;
  final String deviceName;
  final String platform;
  final String appVersion;
  final String ip;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final bool current;

  factory DeviceSession.fromJson(Map<String, dynamic> json) {
    return DeviceSession(
      id: (json['id'] as num?)?.toInt() ?? 0,
      deviceName: json['device_name']?.toString() ?? '',
      platform: json['platform']?.toString() ?? '',
      appVersion: json['app_version']?.toString() ?? '',
      ip: json['ip']?.toString() ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        ((json['created_at'] as num?)?.toInt() ?? 0) * 1000,
      ),
      lastUsedAt: DateTime.fromMillisecondsSinceEpoch(
        ((json['last_used_at'] as num?)?.toInt() ?? 0) * 1000,
      ),
      current: json['current'] == true,
    );
  }
}
