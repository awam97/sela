import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import '../shared/user_avatar.dart';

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

  Future<void> _editProfile() async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditProfileSheet(
        apiClient: widget.controller.apiClient,
        user: widget.controller.user!,
      ),
    );
    if (changed == true && mounted) {
      await widget.controller.loadMe();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث بياناتك بنجاح.')),
        );
      }
    }
  }

  Future<void> _manageDevices() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DevicesScreen(apiClient: widget.controller.apiClient),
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
          _ProfileHeader(user: user, onEditPicture: _editProfile),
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
              subtitle: const Text('تحديث الاسم أو رفع صورة جديدة.'),
              onTap: _editProfile,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.devices_outlined),
              title: const Text('أجهزتي وجلساتي'),
              subtitle: const Text('الأجهزة المسجّلة بهذا الحساب وإلغاء أي جلسة.'),
              onTap: _manageDevices,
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
              UserAvatar(name: user.name, photoUrl: user.photoUrl, radius: 38),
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

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.apiClient,
    required this.user,
  });

  final ApiClient apiClient;
  final ApiUser user;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.user.name,
  );
  Uint8List? _pickedBytes;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 85,
    );
    if (file == null) {
      return;
    }
    final bytes = await file.readAsBytes();
    if (mounted) {
      setState(() => _pickedBytes = bytes);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final name = _name.text.trim();
      if (name != widget.user.name) {
        await widget.apiClient.updateName(name);
      }
      final bytes = _pickedBytes;
      if (bytes != null) {
        final photoUrl = await widget.apiClient.updatePhoto(bytes);
        if (photoUrl.isNotEmpty) {
          widget.apiClient.forgetPhoto(photoUrl);
        }
      }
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'تعديل البيانات والصورة',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Center(
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _saving ? null : _pickPhoto,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_pickedBytes != null)
                        CircleAvatar(
                          radius: 42,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          foregroundImage: MemoryImage(_pickedBytes!),
                          onForegroundImageError: (_, _) {},
                          child: const Text(''),
                        )
                      else
                        UserAvatar(
                          name: widget.user.name,
                          photoUrl: widget.user.photoUrl,
                          radius: 42,
                        ),
                      const Positioned(
                        bottom: 0,
                        right: 0,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.photo_camera, size: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'الاسم'),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'الاسم مطلوب.';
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

class DevicesScreen extends StatefulWidget {
  const DevicesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  var _loading = true;
  var _error = '';
  var _devices = <DeviceSession>[];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final devices = await widget.apiClient.devices();
      if (mounted) {
        setState(() {
          _devices = devices;
          _loading = false;
        });
      }
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'تعذر تحميل البيانات.';
      });
    }
  }

  Future<void> _revoke(DeviceSession session) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إلغاء الجلسة؟'),
        content: Text('سيتم تسجيل خروج جهاز «${session.deviceName}».'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await widget.apiClient.revokeDevice(session.id);
      await _load();
    } on Exception catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException && error.apiMessage.isNotEmpty
                  ? error.apiMessage
                  : 'حدث خطأ غير متوقع.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أجهزتي وجلساتي')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'الأجهزة المسجّلة بهذا الحساب',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_devices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: Text('لا توجد أجهزة مسجّلة.')),
                    )
                  else
                    for (final session in _devices) _DeviceTile(
                      session: session,
                      onRevoke: session.current ? null : () => _revoke(session),
                    ),
                ],
              ),
            ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.session, this.onRevoke});

  final DeviceSession session;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final lastUsed = session.lastUsedAt;
    final when = now.difference(lastUsed).inDays <= 1
        ? 'استُخدم مؤخراً'
        : 'آخر استخدام قبل ${now.difference(lastUsed).inDays} يوم';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(
          session.platform.toLowerCase() == 'ios'
              ? Icons.phone_iphone
              : Icons.phone_android,
        ),
        title: Text(
          session.deviceName.isEmpty ? 'جهاز غير معروف' : session.deviceName,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('التطبيق ${session.appVersion} - $when'),
            if (session.ip.isNotEmpty) Text('آخر عنوان IP: ${session.ip}'),
          ],
        ),
        trailing: session.current
            ? const Chip(label: Text('هذا الجهاز'), visualDensity: VisualDensity.compact)
            : onRevoke == null
            ? null
            : IconButton(
                tooltip: 'إلغاء الجلسة',
                icon: const Icon(Icons.logout),
                onPressed: onRevoke,
              ),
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
