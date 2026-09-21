import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela_plus_app/src/core/api_client.dart';
import 'package:sela_plus_app/src/core/token_store.dart';

import 'helpers/fakes.dart';

void main() {
  test('login stores tokens in the token store', () async {
    final store = MemoryTokenStore();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    dio.httpClientAdapter = QueueAdapter([
      AdapterReply.json(200, {
        'tokens': tokenJson('access-1', 'refresh-1'),
        'user': userJson('student'),
      }),
    ]);
    final client = ApiClient(
      baseUrl: 'https://example.test/api/v1/',
      tokenStore: store,
      dio: dio,
    );

    final session = await client.login(
      username: 'student',
      password: 'secret',
      deviceName: 'test',
      platform: 'android',
      appVersion: '1.0.0',
    );

    expect(session.user.type, 'student');
    expect((await store.read())?.accessToken, 'access-1');
  });

  test('401 requests refresh and retry once', () async {
    final store = MemoryTokenStore();
    await store.save(
      AuthTokens(
        accessToken: 'old-access',
        refreshToken: 'old-refresh',
        expiresAt: DateTime.now().add(const Duration(minutes: 1)),
        sessionId: 7,
      ),
    );
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1/'));
    final adapter = QueueAdapter([
      AdapterReply.json(401, {
        'error': {'code': 'unauthorized', 'message': 'انتهت الجلسة'},
      }),
      AdapterReply.json(200, {
        'tokens': tokenJson('new-access', 'new-refresh'),
      }),
      AdapterReply.json(200, {'ok': true}),
    ]);
    dio.httpClientAdapter = adapter;
    final client = ApiClient(
      baseUrl: 'https://example.test/api/v1/',
      tokenStore: store,
      dio: dio,
    );

    final response = await client.dio.get<Map<String, dynamic>>('me');

    expect(response.data?['ok'], isTrue);
    expect((await store.read())?.accessToken, 'new-access');
    expect(adapter.requests.map((request) => request.path), [
      'me',
      'auth/refresh',
      'me',
    ]);
  });

  test('rejects non HTTPS base URLs', () {
    expect(
      () => ApiClient(
        baseUrl: 'http://example.test/api/v1/',
        tokenStore: MemoryTokenStore(),
      ),
      throwsArgumentError,
    );
  });
}
