import 'package:flutter/material.dart';

import '../../core/api_client.dart';

class AdminStudentEditScreen extends StatefulWidget {
  const AdminStudentEditScreen({
    required this.apiClient,
    this.student,
    super.key,
  });

  final ApiClient apiClient;

  /// When null the screen creates a new student; otherwise it edits this one.
  final Map<String, dynamic>? student;

  @override
  State<AdminStudentEditScreen> createState() => _AdminStudentEditScreenState();
}

class _AdminStudentEditScreenState extends State<AdminStudentEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _mother;
  late final TextEditingController _phone;
  late final TextEditingController _roll;
  late final TextEditingController _password;
  late String _sex;
  late bool _active;
  bool _busy = false;

  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  int? _classId;
  int? _sectionId;
  bool _classesLoading = true;

  bool get _editing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _name = TextEditingController(text: student?['name']?.toString() ?? '');
    _mother = TextEditingController(text: student?['mother']?.toString() ?? '');
    _phone = TextEditingController(text: student?['phone']?.toString() ?? '');
    if (_editing) {
      _roll = TextEditingController(
        text: student?['nationalid']?.toString() ?? '',
      );
    } else {
      _roll = TextEditingController(text: student?['roll']?.toString() ?? '');
    }
    _password = TextEditingController();
    _sex = student?['gender']?.toString() == 'female' ? 'female' : 'male';
    _active = student?['active'] == true;
    if (!_editing) {
      _loadPickups();
    } else {
      setState(() => _classesLoading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _mother.dispose();
    _phone.dispose();
    _roll.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _loadPickups() async {
    final classesData = await widget.apiClient.getMap('admin/classes');
    setState(() {
      _classes = (classesData['classes'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
      _classesLoading = false;
    });
  }

  Future<void> _loadSections(int classId) async {
    final sectionsData = await widget.apiClient.getMap(
      'admin/sections',
      queryParameters: {'class_id': '$classId'},
    );
    setState(() {
      _sections = (sectionsData['sections'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (!_editing && _classId == null) {
      _showSnack('اختر الصف.');
      return;
    }
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'name': _name.text.trim(),
        'mother': _mother.text.trim(),
        'sex': _sex,
        'phone': _phone.text.trim(),
        if (_editing) 'nationalid': _roll.text.trim(),
        if (!_editing) 'roll': _roll.text.trim(),
        if (_password.text.isNotEmpty) 'password': _password.text,
        if (_editing) 'active': _active,
        if (!_editing) 'class_id': _classId!,
        if (!_editing) 'section_id': _sectionId ?? 0,
      };
      if (_editing) {
        await widget.apiClient.putMap(
          'admin/students/${widget.student!['id']}',
          data: body,
        );
      } else {
        await widget.apiClient.postMap('admin/students', data: body);
      }
      _showSnack(_editing ? 'تم تحديث بيانات الطالب.' : 'تم إضافة الطالب.');
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Exception catch (error) {
      _showSnack(
        error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'حدث خطأ غير متوقع.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'تعديل بيانات الطالب' : 'إضافة طالب'),
      ),
      body: _classesLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'الإسم *'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'أدخل الإسم'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _mother,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'إسم الأم *'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'أدخل إسم الأم'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _sex,
                    decoration: const InputDecoration(labelText: 'الجنس'),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('ذكر')),
                      DropdownMenuItem(value: 'female', child: Text('أنثى')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _sex = value);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _roll,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: _editing ? 'الرقم الوطني' : 'رقم القيد',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: _editing
                          ? 'كلمة المرور الجديدة (اختياري)'
                          : 'كلمة المرور *',
                    ),
                    validator: (value) {
                      if (_editing && (value == null || value.isEmpty)) {
                        return null;
                      }
                      if (value == null || value.length < 4) {
                        return 'أربعة أحرف على الأقل';
                      }
                      return null;
                    },
                  ),
                  if (_editing)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('الطالب مفعّل'),
                      value: _active,
                      onChanged: (value) => setState(() => _active = value),
                    ),
                  if (!_editing) ...[
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: _classId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'الصف *'),
                      items: [
                        for (final c in _classes)
                          DropdownMenuItem<int?>(
                            value: (c['id'] as num).toInt(),
                            child: Text(c['name']?.toString() ?? ''),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _classId = value;
                          _sectionId = null;
                          _sections = const [];
                        });
                        if (value != null) {
                          _loadSections(value);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int?>(
                      initialValue: _sectionId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'الفصل (اختياري)',
                      ),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('بدون فصل'),
                        ),
                        for (final s in _sections)
                          DropdownMenuItem<int?>(
                            value: (s['id'] as num).toInt(),
                            child: Text(s['name']?.toString() ?? ''),
                          ),
                      ],
                      onChanged: (value) => setState(() => _sectionId = value),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_editing ? 'حفظ التعديلات' : 'إضافة الطالب'),
                  ),
                ],
              ),
            ),
    );
  }
}
