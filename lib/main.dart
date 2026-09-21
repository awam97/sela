import 'package:flutter/material.dart';

import 'src/app.dart';
import 'src/auth/auth_controller.dart';
import 'src/auth/local_unlock_service.dart';
import 'src/core/api_client.dart';
import 'src/core/app_config.dart';
import 'src/core/secure_token_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final tokenStore = SecureTokenStore();
  final apiClient = ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokenStore: tokenStore,
  );

  runApp(
    SelaApp(
      authController: AuthController(
        apiClient: apiClient,
        tokenStore: tokenStore,
        unlockService: LocalUnlockService(),
      ),
    ),
  );
}
