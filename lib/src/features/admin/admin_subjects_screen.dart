import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import 'admin_academics_shared.dart';

/// المواد الدراسية (subjects) الخاصة بالمرحلة المختارة.
class AdminSubjectsScreen extends StatefulWidget {
  const AdminSubjectsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminSubjectsScreen> createState() => _AdminSubjectsScreenState();
}

class _AdminSubjectsScreenState extends State<AdminSubjectsScreen> {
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
        final subjects = await widget.apiClient.getMap(
          'admin/subjects',
          queryParameters: {'class_id': '$nextClassId'},
        );
        items = (subjects['subjects'] as List? ?? const [])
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
      builder: (_) => _SubjectFormSheet(
        apiClient: widget.apiClient,
        classes: _classes,
        selectedClassId: item == null ? _classId : idOf(item, 'class_id'),
        item: item,
      ),
    );
    if (changed == true) {
      _snack(item == null ? 'تمت إضافة المادة.' : 'تم تعديل المادة.');
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final confirmed = await _confirmDelete(item['name']?.toString() ?? '');
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap('admin/subjects/${item['id']}');
      _snack('تم حذف المادة.');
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
      appBar: AppBar(title: const Text('المواد الدراسية')),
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
                      title: 'مواد المرحلة',
                      subtitle: 'النسب والدرجات القصوى للمرحلة المختارة.',
                      actionLabel: 'إضافة مادة',
                      onAction: () => _openForm(),
                    ),
                    if (_items.isEmpty)
                      const DetailCard(title: 'لا توجد مواد لهذه المرحلة.')
                    else
                      for (final item in _items)
                        AcademicTile(
                          title: item['name']?.toString() ?? '',
                          subtitle:
                              'الأعمال: ${fmt(item['la1'])} · الامتحان: ${fmt(item['la2'])} · النسبة: ${fmt(item['percentage'])}% · الامتحان: ${fmt(item['exam_percentage'])}%',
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

class _SubjectFormSheet extends StatefulWidget {
  const _SubjectFormSheet({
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
  State<_SubjectFormSheet> createState() => _SubjectFormSheetState();
}

class _SubjectFormSheetState extends State<_SubjectFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _percentage;
  late final TextEditingController _examPercentage;
  late final TextEditingController _la1;
  late final TextEditingController _la2;
  late int? _classId;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?['name']?.toString() ?? '');
    _percentage = TextEditingController(text: fmt(item?['percentage'], '50'));
    _examPercentage = TextEditingController(
      text: fmt(item?['exam_percentage'], '40'),
    );
    _la1 = TextEditingController(text: fmt(item?['la1'], '30'));
    _la2 = TextEditingController(text: fmt(item?['la2'], '70'));
    _classId = widget.selectedClassId ?? firstClassId(widget.classes);
  }

  @override
  void dispose() {
    _name.dispose();
    _percentage.dispose();
    _examPercentage.dispose();
    _la1.dispose();
    _la2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _classId == null) {
      return;
    }
    setState(() => _saving = true);
    try {
      final item = widget.item;
      final data = item == null
          ? {
              'class_id': _classId,
              'name': _name.text.trim(),
              'exam_percentage': double.parse(_examPercentage.text),
            }
          : {
              'class_id': _classId,
              'name': _name.text.trim(),
              'percentage': double.parse(_percentage.text),
              'exam_percentage': double.parse(_examPercentage.text),
              'la1': double.parse(_la1.text),
              'la2': double.parse(_la2.text),
            };
      if (item == null) {
        await widget.apiClient.postMap('admin/subjects', data: data);
      } else {
        await widget.apiClient.putMap(
          'admin/subjects/${item['id']}',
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
    final isEdit = widget.item != null;
    return SheetFrame(
      title: isEdit ? 'تعديل مادة' : 'إضافة مادة',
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
            FormTextField(controller: _name, label: 'اسم المادة'),
            const SizedBox(height: 12),
            FormTextField(
              controller: _examPercentage,
              label: 'نسبة الامتحان',
              number: true,
            ),
            if (isEdit) ...[
              const SizedBox(height: 12),
              FormTextField(
                controller: _percentage,
                label: 'نسبة المادة',
                number: true,
              ),
              const SizedBox(height: 12),
              FormTextField(
                controller: _la1,
                label: 'درجة الأعمال',
                number: true,
              ),
              const SizedBox(height: 12),
              FormTextField(
                controller: _la2,
                label: 'درجة الامتحان',
                number: true,
              ),
            ],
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
