import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/app_strings.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  AppStrings.appName,
                  style: Theme.of(context).textTheme.displaySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  controller.locked
                      ? AppStrings.lockedSubtitle
                      : AppStrings.loginTitle,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                if (controller.error != null) ...[
                  _ErrorBanner(message: controller.error!),
                  const SizedBox(height: 16),
                ],
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _username,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: AppStrings.username,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? AppStrings.usernameRequired
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: AppStrings.password,
                        ),
                        onFieldSubmitted: (_) => _submit(),
                        validator: (value) => value == null || value.isEmpty
                            ? AppStrings.passwordRequired
                            : null,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: controller.busy ? null : _submit,
                        child: controller.busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(AppStrings.login),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final deviceName = await _deviceName();
    if (!mounted) {
      return;
    }
    await widget.controller.login(
      username: _username.text.trim(),
      password: _password.text,
      deviceName: deviceName,
      platform: Theme.of(context).platform.name,
      appVersion: '1.0.0',
    );
  }

  Future<String> _deviceName() async {
    try {
      final info = await DeviceInfoPlugin().deviceInfo;
      return info.data['model']?.toString() ??
          info.data['name']?.toString() ??
          'Sela Plus App';
    } catch (_) {
      return 'Sela Plus App';
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          message,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
      ),
    );
  }
}
