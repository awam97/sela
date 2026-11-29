import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../widgets/sela_ui.dart';
import 'dashboard_screen.dart';

/// Sign in with the same username and password as the Sela website.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ApiService.login(_username.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result['status'] == 'success') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const DashboardScreen()));
    } else {
      setState(() => _error = result['message']?.toString() ?? 'تعذر تسجيل الدخول');
    }
  }

  InputDecoration _field(IconData icon, {Widget? suffix}) => InputDecoration(
        prefixIcon: Icon(icon, size: 20, color: SelaColors.muted),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xffF5F8F7),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xffDCE5E3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SelaColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SelaColors.badFg),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SelaColors.badFg, width: 1.5),
        ),
        errorStyle: selaText(12, color: SelaColors.badFg),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: selaText(14, weight: FontWeight.w600, color: SelaColors.text2)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Image.asset('assets/images/logo.png', width: 168, fit: BoxFit.contain),
              ),
              const SizedBox(height: 48),
              Text('مرحباً بعودتك', style: selaText(28, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('سجّل الدخول بحسابك في صلة للمتابعة', style: selaText(15, color: SelaColors.muted)),
              const SizedBox(height: 36),
              _label('اسم المستخدم'),
              TextFormField(
                controller: _username,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                style: selaText(16),
                decoration: _field(Icons.person_outline_rounded),
                validator: (v) => (v ?? '').trim().isEmpty ? 'أدخل اسم المستخدم' : null,
              ),
              const SizedBox(height: 18),
              _label('كلمة المرور'),
              TextFormField(
                controller: _password,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _login(),
                style: selaText(16),
                decoration: _field(
                  Icons.lock_outline_rounded,
                  suffix: IconButton(
                    tooltip: _obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        size: 20, color: SelaColors.muted),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v ?? '').isEmpty ? 'أدخل كلمة المرور' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: SelaColors.badBg, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 20, color: SelaColors.badFg),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(_error!, style: selaText(13, weight: FontWeight.w600, color: SelaColors.badFg))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SelaPrimaryButton('تسجيل الدخول', busy: _loading, onPressed: _login),
            ],
          ),
        ),
      ),
    );
  }
}
