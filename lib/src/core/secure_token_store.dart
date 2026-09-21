import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store.dart';

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _expiresAtKey = 'expires_at';
  static const _sessionIdKey = 'session_id';

  static const _androidOptions = AndroidOptions();

  final FlutterSecureStorage _storage;

  @override
  Future<AuthTokens?> read() async {
    final values = await Future.wait<String?>([
      _storage.read(key: _accessTokenKey, aOptions: _androidOptions),
      _storage.read(key: _refreshTokenKey, aOptions: _androidOptions),
      _storage.read(key: _expiresAtKey, aOptions: _androidOptions),
      _storage.read(key: _sessionIdKey, aOptions: _androidOptions),
    ]);
    if (values.any((value) => value == null || value.isEmpty)) {
      return null;
    }
    return AuthTokens(
      accessToken: values[0]!,
      refreshToken: values[1]!,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(int.parse(values[2]!)),
      sessionId: int.parse(values[3]!),
    );
  }

  @override
  Future<void> save(AuthTokens tokens) async {
    await Future.wait<void>([
      _storage.write(
        key: _accessTokenKey,
        value: tokens.accessToken,
        aOptions: _androidOptions,
      ),
      _storage.write(
        key: _refreshTokenKey,
        value: tokens.refreshToken,
        aOptions: _androidOptions,
      ),
      _storage.write(
        key: _expiresAtKey,
        value: tokens.expiresAt.millisecondsSinceEpoch.toString(),
        aOptions: _androidOptions,
      ),
      _storage.write(
        key: _sessionIdKey,
        value: tokens.sessionId.toString(),
        aOptions: _androidOptions,
      ),
    ]);
  }

  @override
  Future<void> clear() async {
    await Future.wait<void>([
      _storage.delete(key: _accessTokenKey, aOptions: _androidOptions),
      _storage.delete(key: _refreshTokenKey, aOptions: _androidOptions),
      _storage.delete(key: _expiresAtKey, aOptions: _androidOptions),
      _storage.delete(key: _sessionIdKey, aOptions: _androidOptions),
    ]);
  }
}
