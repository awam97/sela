import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela_plus_app/src/app.dart';
import 'package:sela_plus_app/src/auth/auth_controller.dart';
import 'package:sela_plus_app/src/core/api_client.dart';

import 'helpers/fakes.dart';

void main() {
  testWidgets('login screen is Arabic and RTL', (tester) async {
    final store = MemoryTokenStore();
    await tester.pumpWidget(
      SelaApp(
        authController: AuthController(
          apiClient: ApiClient(
            baseUrl: 'https://example.test/api/v1/',
            tokenStore: store,
          ),
          tokenStore: store,
          unlockService: FakeUnlockService(true),
        ),
        textTheme: Typography.material2021().black,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سيلا بلس'), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });
}
