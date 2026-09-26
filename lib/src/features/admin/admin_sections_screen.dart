import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import 'admin_academics_shared.dart';

/// الفصول (sections) الخاصة بالمرحلة الدراسية المختارة.
class AdminSectionsScreen extends StatefulWidget {
  const AdminSectionsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminSectionsScreen> createState() => _AdminSectionsScreenState();
}

class _AdminSectionsScreenState extends State<AdminSectionsScreen> {
  var _loading = true;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _items = const [];
  int? _classId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      final classes = (data['classes'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final nextClassId = classes.any((item) => idOf(item) == _classId)
          ? _classId
          : firstClassId(classes);
      List<Map<String, dynamic>> items = const [];
      if (nextClassId != null) {
        final sections = await widget.apiClient.getMap(
          'admin/sections',
          queryParameters: {'class_id': '$nextClassId'},
        );
        items = (sections['sections'] as List? ?? const [])
            .cast<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _classes = classes;
        _classId = nextClassId;
        _items = items;
        _loading = false;
      });
    } on Exception catch (error) {
      showSheetError(context, error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _selectClass(int? value) async {
    if (value == _classId) {
      return;
    }
    setState(() {
      _classId = value;
      _items = const [];
      _loading = true;
    });
    await _load();
  }

  Future<void> _openForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SectionFormSheet(
        apiClient: widget.apiClient,
        classes: _classes,
        selectedClassId: item == null ? _classId : idOf(item, 'class_id'),
        item: item,
      ),
    );
    if (changed == true) {
      _snack(item == null ? 'تمت إضافة الفصل.' : 'تم تعديل الفصل.');
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await _confirmDelete(item['name']?.toString() ?? '');
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap('admin/sections/${item['id']}');
      _snack('تم حذف الفصل.');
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
      appBar: AppBar(title: const Text('الفصول الدراسية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_classes.isEmpty)
                    const DetailCard(title: 'لا توجد مراحل دراسية بعد.')
                  else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: ClassPicker(
                          classes: _classes,
                          value: _classId,
                          onChanged: _selectClass,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    HeaderCard(
                      title: 'فصول المرحلة',
                      subtitle: 'الفصول الخاصة بالمرحلة المختارة.',
                      actionLabel: 'إضافة فصل',
                      onAction: () => _openForm(),
                    ),
                    if (_items.isEmpty)
                      const DetailCard(title: 'لا توجد فصول لهذه المرحلة.')
                    else
                      for (final item in _items)
                        AcademicTile(
                          title: item['name']?.toString() ?? '',
                          subtitle: 'تابعة للمرحلة المحددة',
                          onEdit: () => _openForm(item),
                          onDelete: () => _delete(item),
                        ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _SectionFormSheet extends StatefulWidget {
  const _SectionFormSheet({
    required this.apiClient,
    required this.classes,
    required this.selectedClassId,
    this.item,
  });

  final ApiClient apiClient;
  final List<Map<String, dynamic>> classes;
  final int? selectedClassId;
  final Map<String, dynamic>? item;

  @override
  State<_SectionFormSheet> createState() => _SectionFormSheetState();
}

class _SectionFormSheetState extends State<_SectionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late int? _classId;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.item?['name']?.toString() ?? '');
    _classId = widget.selectedClassId ?? firstClassId(widget.classes);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _classId == null) {
      return;
    }
    setState(() => _saving = true);
    try {
      final data = {'class_id': _classId, 'name': _name.text.trim()};
      final item = widget.item;
      if (item == null) {
        await widget.apiClient.postMap('admin/sections', data: data);
      } else {
        await widget.apiClient.putMap(
          'admin/sections/${item['id']}',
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
      title: widget.item == null ? 'إضافة فصل' : 'تعديل فصل',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClassPicker(
              classes: widget.classes,
              value: _classId,
              onChanged: (value) => setState(() => _classId = value),
            ),
            const SizedBox(height: 12),
            FormTextField(controller: _name, label: 'اسم الفصل'),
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
