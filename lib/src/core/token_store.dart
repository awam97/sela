abstract class TokenStore {
  Future<AuthTokens?> read();

  Future<void> save(AuthTokens tokens);

  Future<void> clear();
}

class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAt,
    required this.sessionId,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;
  final int sessionId;

  factory AuthTokens.fromJson(Map<String, dynamic> json) {
    final expiresIn = (json['expires_in'] as num?)?.toInt() ?? 900;
    return AuthTokens(
      accessToken: json['access_token']?.toString() ?? '',
      refreshToken: json['refresh_token']?.toString() ?? '',
      expiresAt: DateTime.now().add(Duration(seconds: expiresIn)),
      sessionId: (json['session_id'] as num?)?.toInt() ?? 0,
    );
  }
}
