import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  var _loading = false;

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await widget.controller.loadMe();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _changePassword() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PasswordSheet(apiClient: widget.controller.apiClient),
    );
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير كلمة المرور بنجاح.')),
      );
    }
  }

  void _showUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تعديل الاسم والصورة يحتاج تفعيل endpoint في API.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _ProfileHeader(user: user, onEditPicture: _showUnavailable),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(),
            ),
          DetailCard(
            title: 'بيانات الحساب',
            children: [
              const SizedBox(height: 12),
              _InfoRow(label: 'الاسم', value: user.name),
              _InfoRow(label: 'نوع الحساب', value: _roleName(user.type)),
              if ((user.phone ?? '').isNotEmpty)
                _InfoRow(label: 'الهاتف', value: user.phone!),
              if ((user.schoolName).isNotEmpty)
                _InfoRow(label: 'المدرسة', value: user.schoolName),
              if ((user.year ?? '').isNotEmpty)
                _InfoRow(label: 'العام الدراسي', value: user.year!),
              if ((user.className ?? '').isNotEmpty)
                _InfoRow(label: 'المرحلة', value: user.className!),
              if ((user.sectionName ?? '').isNotEmpty)
                _InfoRow(label: 'الفصل', value: user.sectionName!),
            ],
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset_outlined),
              title: const Text('تغيير كلمة المرور'),
              subtitle: const Text('يحافظ التطبيق على الجلسة حتى تسجل الخروج.'),
              onTap: _changePassword,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('تعديل البيانات والصورة'),
              subtitle: const Text('سيتم تفعيلها بعد إضافة endpoint خاص بها.'),
              onTap: _showUnavailable,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('تسجيل الخروج'),
              onTap: widget.controller.logout,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.user, required this.onEditPicture});

  final ApiUser user;
  final VoidCallback onEditPicture;

  @override
  Widget build(BuildContext context) {
    final initial = user.name.trim().isEmpty ? 'س' : user.name.trim()[0];
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF174A55), Color(0xFF2B7666)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              CircleAvatar(
                radius: 38,
                backgroundColor: Colors.white,
                child: Text(
                  initial,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: const Color(0xFF174A55),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton.filledTonal(
                onPressed: onEditPicture,
                icon: const Icon(Icons.camera_alt_outlined, size: 16),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _roleName(user.type),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordSheet extends StatefulWidget {
  const _PasswordSheet({required this.apiClient});

  final ApiClient apiClient;

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.apiClient.postMap(
        'me/password',
        data: {'current_password': _current.text, 'new_password': _next.text},
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException && error.apiMessage.isNotEmpty
                ? error.apiMessage
                : 'حدث خطأ غير متوقع.',
          ),
        ),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'تغيير كلمة المرور',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              _PasswordField(
                controller: _current,
                label: 'كلمة المرور الحالية',
              ),
              const SizedBox(height: 12),
              _PasswordField(controller: _next, label: 'كلمة المرور الجديدة'),
              const SizedBox(height: 12),
              _PasswordField(
                controller: _confirm,
                label: 'تأكيد كلمة المرور',
                validator: (value) {
                  if ((value ?? '') != _next.text) {
                    return 'كلمة المرور غير متطابقة.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'جار الحفظ...' : 'حفظ'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          (value) {
            if ((value ?? '').length < 8) {
              return 'لا تقل عن 8 أحرف.';
            }
            return null;
          },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

String _roleName(String type) {
  return switch (type) {
    'admin' => 'مدير مدرسة',
    'super' => 'مدير النظام',
    'teacher' => 'معلم',
    'student' => 'طالب',
    _ => type,
  };
}
