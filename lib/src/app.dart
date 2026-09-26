import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'auth/auth_controller.dart';
import 'core/api_client.dart';
import 'core/app_strings.dart';
import 'features/home/home_screen.dart';
import 'features/login/login_screen.dart';
import 'theme/app_theme.dart';

class SelaApp extends StatefulWidget {
  const SelaApp({required this.authController, this.textTheme, super.key});

  final AuthController authController;
  final TextTheme? textTheme;

  @override
  State<SelaApp> createState() => _SelaAppState();
}

class _SelaAppState extends State<SelaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.shared = widget.authController.apiClient;
    widget.authController.restore();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      widget.authController.markBackgrounded();
      return;
    }
    if (state == AppLifecycleState.resumed) {
      widget.authController.unlockIfNeeded();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.authController,
      builder: (context, _) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: AppStrings.appName,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light(
              widget.textTheme ?? GoogleFonts.ibmPlexSansArabicTextTheme(),
            ),
            home: _homeForState(widget.authController),
          ),
        );
      },
    );
  }

  Widget _homeForState(AuthController controller) {
    if (controller.state == AuthState.loading) {
      return const _LoadingScreen();
    }
    if (!controller.isAuthenticated || controller.locked) {
      return LoginScreen(controller: controller);
    }
    return HomeScreen(controller: controller);
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
