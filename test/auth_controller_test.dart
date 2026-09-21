import 'package:flutter_test/flutter_test.dart';
import 'package:sela_plus_app/src/auth/auth_controller.dart';
import 'package:sela_plus_app/src/core/api_client.dart';
import 'package:sela_plus_app/src/core/token_store.dart';

import 'helpers/fakes.dart';

void main() {
  test('locks after 30 seconds in background and unlocks on resume', () async {
    var now = DateTime(2026, 1, 1, 8);
    final store = MemoryTokenStore();
    await store.save(
      AuthTokens(
        accessToken: 'a',
        refreshToken: 'r',
        expiresAt: now.add(const Duration(minutes: 15)),
        sessionId: 1,
      ),
    );
    final controller = AuthController(
      apiClient: ApiClient(
        baseUrl: 'https://example.test/api/v1/',
        tokenStore: store,
      ),
      tokenStore: store,
      unlockService: FakeUnlockService(true),
      now: () => now,
    );

    controller.user = const ApiUser(
      id: 1,
      type: 'student',
      name: 'طالب',
      schoolName: 'مدرسة',
    );
    controller.state = AuthState.authenticated;
    controller.markBackgrounded();
    now = now.add(const Duration(seconds: 31));

    await controller.unlockIfNeeded();

    expect(controller.locked, isFalse);
  });
}
