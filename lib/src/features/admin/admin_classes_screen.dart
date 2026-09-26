import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import 'admin_academics_shared.dart';

/// المراحل الدراسية (classes) — إدارة اسم المرحلة ونظام الدرجات والرسوم.
class AdminClassesScreen extends StatefulWidget {
  const AdminClassesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminClassesScreen> createState() => _AdminClassesScreenState();
}

class _AdminClassesScreenState extends State<AdminClassesScreen> {
  var _loading = true;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      if (!mounted) {
        return;
      }
      setState(() {
        _items = (data['classes'] as List? ?? const [])
            .cast<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _loading = false;
      });
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ClassFormSheet(apiClient: widget.apiClient, item: item),
    );
    if (changed == true) {
      _showSnack(item == null ? 'تمت إضافة المرحلة.' : 'تم تعديل المرحلة.');
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await _confirmDelete(item['name']?.toString() ?? '');
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap('admin/classes/${item['id']}');
      _showSnack('تم حذف المرحلة.');
      await _load();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<bool?> _confirmDelete(String title) async {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: Text('حذف "$title"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
  }

  void _showError(Object error) {
    showSheetError(context, error);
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
      appBar: AppBar(title: const Text('المراحل الدراسية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  HeaderCard(
                    title: 'المراحل الدراسية',
                    subtitle: 'إدارة اسم المرحلة ونظام الدرجات والرسوم.',
                    actionLabel: 'إضافة مرحلة',
                    onAction: () => _openForm(),
                  ),
                  if (_items.isEmpty)
                    const DetailCard(title: 'لا توجد مراحل دراسية بعد.')
                  else
                    for (final item in _items)
                      AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle:
                            '${classTypeName(item['type'])} · الرسوم: ${fmt(item['balance'])}',
                        onEdit: () => _openForm(item),
                        onDelete: () => _delete(item),
                      ),
                ],
              ),
            ),
    );
  }
}

class _ClassFormSheet extends StatefulWidget {
  const _ClassFormSheet({required this.apiClient, this.item});

  final ApiClient apiClient;
  final Map<String, dynamic>? item;

  @override
  State<_ClassFormSheet> createState() => _ClassFormSheetState();
}

class _ClassFormSheetState extends State<_ClassFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _balance;
  late int _type;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?['name']?.toString() ?? '');
    _balance = TextEditingController(text: fmt(item?['balance']));
    _type = (item?['type'] as num?)?.toInt() ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final data = {
        'name': _name.text.trim(),
        'type': _type,
        'balance': double.parse(_balance.text),
      };
      final item = widget.item;
      if (item == null) {
        await widget.apiClient.postMap('admin/classes', data: data);
      } else {
        await widget.apiClient.putMap(
          'admin/classes/${item['id']}',
          data: data,
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      showSheetError(context, error);
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SheetFrame(
      title: widget.item == null ? 'إضافة مرحلة' : 'تعديل مرحلة',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FormTextField(controller: _name, label: 'اسم المرحلة'),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'نظام الدرجات',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem<int>(value: 0, child: Text('أعمال + امتحان')),
                DropdownMenuItem<int>(value: 1, child: Text('فترات/التقييم')),
              ],
              onChanged: (value) => setState(() => _type = value ?? 0),
            ),
            const SizedBox(height: 12),
            FormTextField(
              controller: _balance,
              label: 'الرسوم الدراسية',
              number: true,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'جار الحفظ...' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}
