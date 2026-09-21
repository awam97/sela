import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminExamsScreen extends StatefulWidget {
  const AdminExamsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminExamsScreen> createState() => _AdminExamsScreenState();
}

class _AdminExamsScreenState extends State<AdminExamsScreen> {
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  List<Map<String, dynamic>> _subjects = const [];
  int? _classId;
  int? _sectionId;
  bool _pickupsLoading = true;

  List<Map<String, dynamic>> _exams = const [];
  var _examsYear = '';
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _loadPickups();
  }

  Future<void> _loadPickups() async {
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      final classes = (data['classes'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (mounted) {
        setState(() {
          _classes = classes;
          _pickupsLoading = false;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _pickupsLoading = false);
      }
    }
  }

  Future<void> _loadSections() async {
    final classId = _classId;
    _sections = const [];
    if (classId == null) {
      return;
    }
    try {
      final data = await widget.apiClient.getMap(
        'admin/sections',
        queryParameters: {'class_id': '$classId'},
      );
      if (mounted) {
        setState(() {
          _sections = (data['sections'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        });
      }
    } on Exception {
      // The exam list deals with picker errors; ignore here.
    }
  }

  Future<void> _loadSubjects() async {
    final classId = _classId;
    _subjects = const [];
    if (classId == null) {
      return;
    }
    try {
      final data = await widget.apiClient.getMap(
        'admin/subjects',
        queryParameters: {'class_id': '$classId'},
      );
      if (mounted) {
        setState(() {
          _subjects = (data['subjects'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        });
      }
    } on Exception {
      // Ignored: the create sheet simply finds an empty subject list.
    }
  }

  bool get _targetReady => _classId != null && _sectionId != null;

  Future<void> _loadExams() async {
    if (!_targetReady) {
      return;
    }
    setState(() {
      _loading = true;
      _exams = const [];
    });
    try {
      final data = await widget.apiClient.getMap(
        'admin/exams',
        queryParameters: {'class_id': '$_classId', 'section_id': '$_sectionId'},
      );
      if (mounted) {
        setState(() {
          _examsYear = data['year']?.toString() ?? '';
          _exams = (data['exams'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loading = false;
        });
      }
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openCreate() async {
    if (!_targetReady) {
      return;
    }
    await _loadSubjects();
    if (!mounted) {
      return;
    }
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ExamFormSheet(
        apiClient: widget.apiClient,
        sections: _sections,
        subjects: _subjects,
        classId: _classId,
        sectionId: _sectionId,
      ),
    );
    if (created == true) {
      _showSnack('تمت إضافة الامتحان.');
      _loadExams();
    }
  }

  Future<void> _openEdit(Map<String, dynamic> exam) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ExamFormSheet(
        apiClient: widget.apiClient,
        sections: _sections,
        subjects: _subjects,
        classId: _classId,
        exam: exam,
      ),
    );
    if (updated == true) {
      _showSnack('تم تعديل الامتحان.');
      _loadExams();
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> exam) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الامتحان'),
        content: Text('حذف "${exam['name']}" ودرجات طلابه؟'),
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
      await widget.apiClient.deleteMap('admin/exams/${exam['id']}');
      _showSnack('تم حذف الامتحان.');
      _loadExams();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<void> _setApproval(Map<String, dynamic> exam, bool approved) async {
    try {
      await widget.apiClient.postMap(
        'admin/exams/${exam['id']}/${approved ? 'approve' : 'disapprove'}',
      );
      _showSnack(approved ? 'تمت الموافقة على الامتحان.' : 'تم رفض الامتحان.');
      _loadExams();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<void> _openRoster(Map<String, dynamic> exam) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AdminExamMarksScreen(apiClient: widget.apiClient, exam: exam),
      ),
    );
    _loadExams();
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
      appBar: AppBar(title: const Text('الامتحانات الشهرية')),
      floatingActionButton: FloatingActionButton(
        onPressed: _targetReady ? _openCreate : null,
        tooltip: 'إضافة امتحان',
        child: const Icon(Icons.add),
      ),
      body: _pickupsLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildPickers(),
                const SizedBox(height: 12),
                if (!_targetReady)
                  const DetailCard(title: 'اختر الصف والفصل لعرض الامتحانات.')
                else if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_exams.isEmpty)
                  const DetailCard(title: 'لا توجد امتحانات لهذا الفصل.'),
                if (_examsYear.isNotEmpty)
                  DetailCard(title: 'العام الدراسي $_examsYear'),
                for (final exam in _exams)
                  _ExamTile(
                    exam: exam,
                    onEdit: () => _openEdit(exam),
                    onDelete: () => _confirmDelete(exam),
                    onApprove: () => _setApproval(exam, true),
                    onDisapprove: () => _setApproval(exam, false),
                    onMarks: () => _openRoster(exam),
                  ),
              ],
            ),
    );
  }

  Widget _buildPickers() {
    return Column(
      children: [
        DropdownButtonFormField<int?>(
          initialValue: _classId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'الصف'),
          items: [
            for (final c in _classes)
              DropdownMenuItem<int?>(
                value: (c['id'] as num).toInt(),
                child: Text(c['name']?.toString() ?? ''),
              ),
          ],
          onChanged: (value) async {
            setState(() {
              _classId = value;
              _sectionId = null;
              _exams = const [];
            });
            await _loadSections();
            _loadExams();
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<int?>(
          initialValue: _sectionId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'الفصل'),
          items: [
            for (final s in _sections)
              DropdownMenuItem<int?>(
                value: (s['id'] as num).toInt(),
                child: Text(s['name']?.toString() ?? ''),
              ),
          ],
          onChanged: (value) {
            setState(() => _sectionId = value);
            _loadExams();
          },
        ),
      ],
    );
  }
}

class _ExamFormSheet extends StatefulWidget {
  const _ExamFormSheet({
    required this.apiClient,
    required this.sections,
    required this.subjects,
    required this.classId,
    this.sectionId,
    this.exam,
  });

  final ApiClient apiClient;
  final List<Map<String, dynamic>> sections;
  final List<Map<String, dynamic>> subjects;
  final int? classId;
  final int? sectionId;
  final Map<String, dynamic>? exam;

  @override
  State<_ExamFormSheet> createState() => _ExamFormSheetState();
}

class _ExamFormSheetState extends State<_ExamFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.exam?['name']?.toString() ?? '',
  );
  late final _marks = TextEditingController(
    text: widget.exam?['marks'] is num ? _fmt(widget.exam?['marks']) : '',
  );
  late DateTime _date = _parseDate(widget.exam?['date']?.toString());
  int? _sectionId;
  int? _subjectId;
  var _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _marks.dispose();
    super.dispose();
  }

  static DateTime _parseDate(String? value) {
    if (value == null || value.isEmpty) {
      return DateTime.now();
    }
    final parts = value.split('-');
    if (parts.length != 3) {
      return DateTime.now();
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return DateTime.now();
    }
    return DateTime(year, month, day);
  }

  String get _dateString {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    if (widget.exam == null && _subjectId == null) {
      _showSnack('اختر المادة.');
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final exam = widget.exam;
      final sectionId = _sectionId ?? widget.sectionId ?? 0;
      if (exam == null) {
        await widget.apiClient.postMap(
          'admin/exams',
          data: {
            'class_id': widget.classId,
            'section_id': sectionId,
            'subject_id': _subjectId,
            'name': _name.text.trim(),
            'marks': double.parse(_marks.text),
            'date': _dateString,
          },
        );
      } else {
        await widget.apiClient.putMap(
          'admin/exams/${exam['id']}',
          data: {
            'section_id': sectionId,
            'name': _name.text.trim(),
            'marks': double.parse(_marks.text),
            'date': _dateString,
          },
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Exception catch (error) {
      _showSnack(
        error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'حدث خطأ غير متوقع.',
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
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
    final isEdit = widget.exam != null;
    final marksMax = widget.exam?['marks']?.toString() ?? '';
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              isEdit ? 'تعديل الامتحان' : 'إضافة امتحان شهري',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'اسم الامتحان'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'أدخل الاسم.'
                  : null,
            ),
            const SizedBox(height: 14),
            if (!isEdit)
              DropdownButtonFormField<int?>(
                initialValue: _subjectId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'المادة'),
                items: [
                  for (final s in widget.subjects)
                    DropdownMenuItem<int?>(
                      value: (s['id'] as num).toInt(),
                      child: Text(s['name']?.toString() ?? ''),
                    ),
                ],
                onChanged: (value) => setState(() => _subjectId = value),
              )
            else
              DetailCard(
                title: 'المادة',
                subtitle: widget.exam?['subject']?.toString() ?? '',
              ),
            if (!isEdit) const SizedBox(height: 14),
            DropdownButtonFormField<int?>(
              initialValue: _sectionId ?? widget.sectionId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'الفصل'),
              items: [
                for (final s in widget.sections)
                  DropdownMenuItem<int?>(
                    value: (s['id'] as num).toInt(),
                    child: Text(s['name']?.toString() ?? ''),
                  ),
              ],
              onChanged: (value) => setState(() => _sectionId = value),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _marks,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'مجموع الدرجات'),
              validator: (value) {
                final number = double.tryParse(value ?? '');
                if (number == null || number <= 0 || number > 1000) {
                  return 'مجموع الدرجات غير صالح.';
                }
                return null;
              },
            ),
            if (isEdit) Text('الحالي: $marksMax'),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(_dateString),
              trailing: const Text('تغيير اليوم'),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'جار الحفظ...' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamTile extends StatelessWidget {
  const _ExamTile({
    required this.exam,
    required this.onEdit,
    required this.onDelete,
    required this.onApprove,
    required this.onDisapprove,
    required this.onMarks,
  });

  final Map<String, dynamic> exam;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onApprove;
  final VoidCallback onDisapprove;
  final VoidCallback onMarks;

  @override
  Widget build(BuildContext context) {
    final approved = exam['approved'] == true;
    final date = exam['date']?.toString() ?? '';
    final title = exam['name']?.toString() ?? '';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            title: Text(title),
            subtitle: Text(
              '${exam['subject'] ?? ''} · $date · الدرجة: ${_fmt(exam['marks'])}',
            ),
            trailing: Chip(
              label: Text(approved ? 'معتمد' : 'غير معتمد'),
              backgroundColor: approved
                  ? Colors.green.shade100
                  : Colors.orange.shade100,
              labelStyle: TextStyle(
                color: approved
                    ? Colors.green.shade800
                    : Colors.orange.shade900,
                fontSize: 12,
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton.icon(
                onPressed: onMarks,
                icon: const Icon(Icons.edit_note, size: 18),
                label: const Text('ترصيد الدرجات'),
              ),
              TextButton.icon(
                onPressed: approved ? onDisapprove : onApprove,
                icon: Icon(
                  approved ? Icons.block : Icons.check_circle_outline,
                  size: 18,
                ),
                label: Text(approved ? 'رفض' : 'اعتماد'),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('تعديل'),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'حذف',
                icon: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AdminExamMarksScreen extends StatefulWidget {
  const AdminExamMarksScreen({
    required this.apiClient,
    required this.exam,
    super.key,
  });

  final ApiClient apiClient;
  final Map<String, dynamic> exam;

  @override
  State<AdminExamMarksScreen> createState() => _AdminExamMarksScreenState();
}

class _AdminExamMarksScreenState extends State<AdminExamMarksScreen> {
  var _students = <Map<String, dynamic>>[];
  final _markControllers = <int, TextEditingController>{};
  var _loading = true;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final controller in _markControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.apiClient.getMap(
        'admin/exams/${widget.exam['id']}/marks',
      );
      if (!mounted) {
        return;
      }
      for (final controller in _markControllers.values) {
        controller.dispose();
      }
      _markControllers.clear();
      final students = (data['students'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      for (final student in students) {
        final id = (student['student_id'] as num).toInt();
        _markControllers[id] = TextEditingController(
          text: _fmt(student['mark']),
        );
      }
      setState(() {
        _students = students;
        _loading = false;
      });
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.apiClient.putMap(
        'admin/exams/${widget.exam['id']}/marks',
        data: {
          'entries': [
            for (final student in _students)
              {
                'student_id': student['student_id'],
                'mark':
                    double.tryParse(
                      _markControllers[(student['student_id'] as num).toInt()]
                              ?.text ??
                          '',
                    ) ??
                    0,
              },
          ],
        },
      );
      _showSnack('تم حفظ درجات الامتحان.');
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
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
    final max = _fmt(widget.exam['marks']);
    return Scaffold(
      appBar: AppBar(title: Text(widget.exam['name']?.toString() ?? '')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                DetailCard(
                  title: widget.exam['subject']?.toString() ?? '',
                  subtitle: 'اكتب درجة كل طالب (الحد الأقصى $max).',
                ),
                for (final student in _students)
                  _MarkRow(
                    student: student,
                    controller:
                        _markControllers[(student['student_id'] as num)
                            .toInt()]!,
                  ),
                if (_students.isNotEmpty)
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'جار الحفظ...' : 'حفظ الدرجات'),
                  ),
              ],
            ),
    );
  }
}

class _MarkRow extends StatefulWidget {
  const _MarkRow({required this.student, required this.controller});

  final Map<String, dynamic> student;
  final TextEditingController controller;

  @override
  State<_MarkRow> createState() => _MarkRowState();
}

class _MarkRowState extends State<_MarkRow> {
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.student['name']?.toString() ?? '',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            SizedBox(
              width: 110,
              child: TextField(
                controller: widget.controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  labelText: 'الدرجة',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _fmt(dynamic value) {
  if (value is! num) {
    return value?.toString() ?? '';
  }
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
