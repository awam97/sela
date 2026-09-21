import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:sela_plus_app/src/auth/local_unlock_service.dart';
import 'package:sela_plus_app/src/core/token_store.dart';

class MemoryTokenStore implements TokenStore {
  AuthTokens? tokens;
  var cleared = false;

  @override
  Future<void> clear() async {
    cleared = true;
    tokens = null;
  }

  @override
  Future<AuthTokens?> read() async => tokens;

  @override
  Future<void> save(AuthTokens tokens) async {
    this.tokens = tokens;
  }
}

class FakeUnlockService extends LocalUnlockService {
  FakeUnlockService(this.result);

  final bool result;

  @override
  Future<bool> unlock() async => result;
}

Map<String, Object?> tokenJson(String access, String refresh) {
  return {
    'access_token': access,
    'refresh_token': refresh,
    'expires_in': 900,
    'token_type': 'Bearer',
    'session_id': 7,
  };
}

Map<String, Object?> userJson(String type) {
  return {
    'id': 1,
    'type': type,
    'name': type == 'teacher' ? 'معلم' : 'طالب',
    'school': {'id': 1, 'name': 'مدرسة'},
    'year': '2025-2026',
  };
}

class AdapterReply {
  AdapterReply(this.statusCode, this.body);

  factory AdapterReply.json(int statusCode, Map<String, Object?> body) {
    return AdapterReply(statusCode, jsonEncode(body));
  }

  final int statusCode;
  final String body;
}

class QueueAdapter implements HttpClientAdapter {
  QueueAdapter(this.replies);

  final List<AdapterReply> replies;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies.removeAt(0);
    return ResponseBody.fromString(
      reply.body,
      reply.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
