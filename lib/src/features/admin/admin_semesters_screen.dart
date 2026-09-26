import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import 'admin_academics_shared.dart';

/// الفترات الدراسية (semesters) المستخدمة في استمارة الدرجات.
class AdminSemestersScreen extends StatefulWidget {
  const AdminSemestersScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminSemestersScreen> createState() => _AdminSemestersScreenState();
}

class _AdminSemestersScreenState extends State<AdminSemestersScreen> {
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
      final data = await widget.apiClient.getMap('admin/semesters');
      if (!mounted) {
        return;
      }
      setState(() {
        _items = (data['semesters'] as List? ?? const [])
            .cast<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _loading = false;
      });
    } on Exception catch (error) {
      showSheetError(context, error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _SemesterFormSheet(apiClient: widget.apiClient, item: item),
    );
    if (changed == true) {
      _snack(
        item == null
            ? 'تمت إضافة الفترة الدراسية.'
            : 'تم تعديل الفترة الدراسية.',
      );
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await _confirmDelete(item['name']?.toString() ?? '');
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap('admin/semesters/${item['id']}');
      _snack('تم حذف الفترة الدراسية.');
      await _load();
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      showSheetError(context, error);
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

  void _snack(String message) {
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
      appBar: AppBar(title: const Text('الفترات الدراسية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  HeaderCard(
                    title: 'الفترات الدراسية للشهادة',
                    subtitle: 'الفترات المستخدمة في استمارة الدرجات.',
                    actionLabel: 'إضافة فترة دراسية',
                    onAction: () => _openForm(),
                  ),
                  if (_items.isEmpty)
                    const DetailCard(title: 'لا توجد فترات دراسية بعد.')
                  else
                    for (final item in _items)
                      AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle: classTypeName(item['type']),
                        onEdit: () => _openForm(item),
                        onDelete: () => _delete(item),
                      ),
                ],
              ),
            ),
    );
  }
}

class _SemesterFormSheet extends StatefulWidget {
  const _SemesterFormSheet({required this.apiClient, this.item});

  final ApiClient apiClient;
  final Map<String, dynamic>? item;

  @override
  State<_SemesterFormSheet> createState() => _SemesterFormSheetState();
}

class _SemesterFormSheetState extends State<_SemesterFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late int _type;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.item?['name']?.toString() ?? '');
    _type = (widget.item?['type'] as num?)?.toInt() ?? 0;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final data = {'name': _name.text.trim(), 'type': _type};
      final item = widget.item;
      if (item == null) {
        await widget.apiClient.postMap('admin/semesters', data: data);
      } else {
        await widget.apiClient.putMap(
          'admin/semesters/${item['id']}',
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
      title: widget.item == null ? 'إضافة فترة دراسية' : 'تعديل فترة دراسية',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FormTextField(controller: _name, label: 'الاسم'),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _type,
              decoration: const InputDecoration(
                labelText: 'النظام',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem<int>(value: 0, child: Text('أعمال + امتحان')),
                DropdownMenuItem<int>(value: 1, child: Text('درجة واحدة')),
              ],
              onChanged: (value) => setState(() => _type = value ?? 0),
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
