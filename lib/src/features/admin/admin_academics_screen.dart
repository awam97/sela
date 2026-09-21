import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminAcademicsScreen extends StatefulWidget {
  const AdminAcademicsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminAcademicsScreen> createState() => _AdminAcademicsScreenState();
}

class _AdminAcademicsScreenState extends State<AdminAcademicsScreen> {
  var _loading = true;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  List<Map<String, dynamic>> _subjects = const [];
  List<Map<String, dynamic>> _semesters = const [];
  int? _classId;
  var _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final classesData = await widget.apiClient.getMap('admin/classes');
      final classes = (classesData['classes'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final nextClassId = classes.any((item) => _id(item) == _classId)
          ? _classId
          : (classes.isEmpty ? null : _id(classes.first));
      List<Map<String, dynamic>> sections = const [];
      List<Map<String, dynamic>> subjects = const [];
      if (nextClassId != null) {
        sections = await _fetchList(
          path: 'admin/sections',
          key: 'sections',
          query: {'class_id': '$nextClassId'},
        );
        subjects = await _fetchList(
          path: 'admin/subjects',
          key: 'subjects',
          query: {'class_id': '$nextClassId'},
        );
      }
      final semesters = await _fetchList(
        path: 'admin/semesters',
        key: 'semesters',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _classes = classes;
        _classId = nextClassId;
        _sections = sections;
        _subjects = subjects;
        _semesters = semesters;
        _loading = false;
      });
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<List<Map<String, dynamic>>> _fetchList({
    required String path,
    required String key,
    Map<String, dynamic>? query,
  }) async {
    final data = await widget.apiClient.getMap(path, queryParameters: query);
    return (data[key] as List? ?? const [])
        .cast<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _selectClass(int? value) async {
    if (value == _classId) {
      return;
    }
    setState(() {
      _classId = value;
      _sections = const [];
      _subjects = const [];
      _loading = true;
    });
    await _load();
  }

  Future<void> _openClassForm([Map<String, dynamic>? item]) async {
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

  Future<void> _openSectionForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SectionFormSheet(
        apiClient: widget.apiClient,
        classes: _classes,
        selectedClassId: item == null ? _classId : _id(item, 'class_id'),
        item: item,
      ),
    );
    if (changed == true) {
      _showSnack(item == null ? 'تمت إضافة الفصل.' : 'تم تعديل الفصل.');
      await _load();
    }
  }

  Future<void> _openSubjectForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SubjectFormSheet(
        apiClient: widget.apiClient,
        classes: _classes,
        selectedClassId: item == null ? _classId : _id(item, 'class_id'),
        item: item,
      ),
    );
    if (changed == true) {
      _showSnack(item == null ? 'تمت إضافة المادة.' : 'تم تعديل المادة.');
      await _load();
    }
  }

  Future<void> _openSemesterForm([Map<String, dynamic>? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _SemesterFormSheet(apiClient: widget.apiClient, item: item),
    );
    if (changed == true) {
      _showSnack(
        item == null ? 'تمت إضافة الفصل الدراسي.' : 'تم تعديل الفصل الدراسي.',
      );
      await _load();
    }
  }

  Future<void> _confirmDelete({
    required String title,
    required String path,
    required String success,
  }) async {
    final confirmed = await showDialog<bool>(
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
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap(path);
      _showSnack(success);
      await _load();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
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
      appBar: AppBar(title: const Text('الإعدادات الأكاديمية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _HeaderCard(
                    title: 'المراحل الدراسية',
                    subtitle: 'إدارة اسم المرحلة ونظام الدرجات والرسوم.',
                    actionLabel: 'إضافة مرحلة',
                    onAction: () => _openClassForm(),
                  ),
                  if (_classes.isEmpty)
                    const DetailCard(title: 'لا توجد مراحل دراسية بعد.')
                  else
                    for (final item in _classes)
                      _AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle:
                            '${_classTypeName(item['type'])} · الرسوم: ${_fmt(item['balance'])}',
                        onEdit: () => _openClassForm(item),
                        onDelete: () => _confirmDelete(
                          title: item['name']?.toString() ?? '',
                          path: 'admin/classes/${item['id']}',
                          success: 'تم حذف المرحلة.',
                        ),
                      ),
                  const SizedBox(height: 12),
                  if (_classes.isNotEmpty) ...[
                    Card(
                      child: ExpansionTile(
                        initiallyExpanded: _filtersExpanded,
                        onExpansionChanged: (value) =>
                            setState(() => _filtersExpanded = value),
                        leading: const Icon(Icons.tune_outlined),
                        title: const Text('الفلاتر'),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        children: [
                          DropdownButtonFormField<int>(
                            initialValue: _classId,
                            decoration: const InputDecoration(
                              labelText: 'المرحلة الحالية',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              for (final item in _classes)
                                DropdownMenuItem<int>(
                                  value: _id(item),
                                  child: Text(item['name']?.toString() ?? ''),
                                ),
                            ],
                            onChanged: _selectClass,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _HeaderCard(
                    title: 'الفصول',
                    subtitle: 'الفصول الخاصة بالمرحلة المحددة.',
                    actionLabel: 'إضافة فصل',
                    onAction: _classes.isEmpty
                        ? null
                        : () => _openSectionForm(),
                  ),
                  if (_sections.isEmpty)
                    const DetailCard(title: 'لا توجد فصول لهذه المرحلة.')
                  else
                    for (final item in _sections)
                      _AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle: 'تابعة للمرحلة المحددة',
                        onEdit: () => _openSectionForm(item),
                        onDelete: () => _confirmDelete(
                          title: item['name']?.toString() ?? '',
                          path: 'admin/sections/${item['id']}',
                          success: 'تم حذف الفصل.',
                        ),
                      ),
                  const SizedBox(height: 12),
                  _HeaderCard(
                    title: 'المواد',
                    subtitle: 'النسب والدرجات القصوى لمواد المرحلة المحددة.',
                    actionLabel: 'إضافة مادة',
                    onAction: _classes.isEmpty
                        ? null
                        : () => _openSubjectForm(),
                  ),
                  if (_subjects.isEmpty)
                    const DetailCard(title: 'لا توجد مواد لهذه المرحلة.')
                  else
                    for (final item in _subjects)
                      _AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle:
                            'الأعمال: ${_fmt(item['la1'])} · الامتحان: ${_fmt(item['la2'])} · النسبة: ${_fmt(item['percentage'])}% · الامتحان: ${_fmt(item['exam_percentage'])}%',
                        onEdit: () => _openSubjectForm(item),
                        onDelete: () => _confirmDelete(
                          title: item['name']?.toString() ?? '',
                          path: 'admin/subjects/${item['id']}',
                          success: 'تم حذف المادة.',
                        ),
                      ),
                  const SizedBox(height: 12),
                  _HeaderCard(
                    title: 'الفترات الدراسية للشهادة',
                    subtitle: 'الفترات المستخدمة في استمارة الدرجات.',
                    actionLabel: 'إضافة فترة دراسية',
                    onAction: () => _openSemesterForm(),
                  ),
                  if (_semesters.isEmpty)
                    const DetailCard(title: 'لا توجد فترات دراسية بعد.')
                  else
                    for (final item in _semesters)
                      _AcademicTile(
                        title: item['name']?.toString() ?? '',
                        subtitle: _classTypeName(item['type']),
                        onEdit: () => _openSemesterForm(item),
                        onDelete: () => _confirmDelete(
                          title: item['name']?.toString() ?? '',
                          path: 'admin/semesters/${item['id']}',
                          success: 'تم حذف الفترة الدراسية.',
                        ),
                      ),
                ],
              ),
            ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(subtitle),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class _AcademicTile extends StatelessWidget {
  const _AcademicTile({
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final String subtitle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onEdit,
              tooltip: 'تعديل',
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'حذف',
              icon: Icon(
                Icons.delete_outline,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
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
    _balance = TextEditingController(text: _fmt(item?['balance']));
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
      _showSheetError(context, error);
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: widget.item == null ? 'إضافة مرحلة' : 'تعديل مرحلة',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TextField(controller: _name, label: 'اسم المرحلة'),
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
            _TextField(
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
    _classId = widget.selectedClassId ?? _firstClassId(widget.classes);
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
      _showSheetError(context, error);
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: widget.item == null ? 'إضافة فصل' : 'تعديل فصل',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ClassPicker(
              classes: widget.classes,
              value: _classId,
              onChanged: (value) => setState(() => _classId = value),
            ),
            const SizedBox(height: 12),
            _TextField(controller: _name, label: 'اسم الفصل'),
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
    _percentage = TextEditingController(text: _fmt(item?['percentage'], '50'));
    _examPercentage = TextEditingController(
      text: _fmt(item?['exam_percentage'], '40'),
    );
    _la1 = TextEditingController(text: _fmt(item?['la1'], '30'));
    _la2 = TextEditingController(text: _fmt(item?['la2'], '70'));
    _classId = widget.selectedClassId ?? _firstClassId(widget.classes);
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
      _showSheetError(context, error);
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;
    return _SheetFrame(
      title: isEdit ? 'تعديل مادة' : 'إضافة مادة',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ClassPicker(
              classes: widget.classes,
              value: _classId,
              onChanged: (value) => setState(() => _classId = value),
            ),
            const SizedBox(height: 12),
            _TextField(controller: _name, label: 'اسم المادة'),
            const SizedBox(height: 12),
            _TextField(
              controller: _examPercentage,
              label: 'نسبة الامتحان',
              number: true,
            ),
            if (isEdit) ...[
              const SizedBox(height: 12),
              _TextField(
                controller: _percentage,
                label: 'نسبة المادة',
                number: true,
              ),
              const SizedBox(height: 12),
              _TextField(controller: _la1, label: 'درجة الأعمال', number: true),
              const SizedBox(height: 12),
              _TextField(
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
      _showSheetError(context, error);
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      title: widget.item == null ? 'إضافة فترة دراسية' : 'تعديل فترة دراسية',
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TextField(controller: _name, label: 'الاسم'),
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

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.label,
    this.number = false,
  });

  final TextEditingController controller;
  final String label;
  final bool number;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return 'هذا الحقل مطلوب.';
        }
        if (number && double.tryParse(text) == null) {
          return 'أدخل رقماً صحيحاً.';
        }
        return null;
      },
    );
  }
}

class _ClassPicker extends StatelessWidget {
  const _ClassPicker({
    required this.classes,
    required this.value,
    required this.onChanged,
  });

  final List<Map<String, dynamic>> classes;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'المرحلة الدراسية',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final item in classes)
          DropdownMenuItem<int>(
            value: _id(item),
            child: Text(item['name']?.toString() ?? ''),
          ),
      ],
      validator: (value) => value == null ? 'اختر الفصل.' : null,
      onChanged: onChanged,
    );
  }
}

int _id(Map<String, dynamic> item, [String key = 'id']) {
  return (item[key] as num?)?.toInt() ?? 0;
}

int? _firstClassId(List<Map<String, dynamic>> classes) {
  return classes.isEmpty ? null : _id(classes.first);
}

String _classTypeName(Object? value) {
  final type = (value as num?)?.toInt() ?? 0;
  return type == 0 ? 'أعمال + امتحان' : 'فترات/التقييم';
}

String _fmt(Object? value, [String empty = '0']) {
  if (value is num) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }
  final text = value?.toString() ?? '';
  return text.isEmpty ? empty : text;
}

void _showSheetError(BuildContext context, Object error) {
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
