import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminReportMarksScreen extends StatefulWidget {
  const AdminReportMarksScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminReportMarksScreen> createState() => _AdminReportMarksScreenState();
}

class _AdminReportMarksScreenState extends State<AdminReportMarksScreen> {
  List<Map<String, dynamic>> _semesters = const [];
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  List<Map<String, dynamic>> _subjects = const [];
  int? _semesterId;
  int? _classId;
  int? _sectionId;
  int? _subjectId;
  bool _pickupsLoading = true;

  Map<String, dynamic> _roster = const {};
  var _students = <Map<String, dynamic>>[];
  final _la1Controllers = <int, TextEditingController>{};
  final _la2Controllers = <int, TextEditingController>{};
  final _commentControllers = <int, TextEditingController>{};
  var _loading = false;
  var _saving = false;

  Map<String, dynamic> get _subjectInfo {
    final subject = _roster['subject'];
    return subject is Map ? Map<String, dynamic>.from(subject) : const {};
  }

  bool get _hasSecondPart {
    final la2 = _subjectInfo['la2'];
    return (la2 is num ? la2 : 0) > 0;
  }

  @override
  void initState() {
    super.initState();
    _loadPickups();
  }

  @override
  void dispose() {
    for (final controller in _la1Controllers.values) {
      controller.dispose();
    }
    for (final controller in _la2Controllers.values) {
      controller.dispose();
    }
    for (final controller in _commentControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPickups() async {
    try {
      final semesters = await widget.apiClient.getMap('admin/semesters');
      final classes = await widget.apiClient.getMap('admin/classes');
      if (mounted) {
        setState(() {
          _semesters = (semesters['semesters'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _classes = (classes['classes'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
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
      // Ignored: the roster load reports picker errors.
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
      // Ignored.
    }
  }

  bool get _targetReady =>
      _semesterId != null &&
      _classId != null &&
      _sectionId != null &&
      _subjectId != null;

  Future<void> _loadRoster() async {
    if (!_targetReady) {
      return;
    }
    setState(() {
      _loading = true;
      _roster = const {};
      _students = const [];
    });
    try {
      final data = await widget.apiClient.getMap(
        'admin/marks',
        queryParameters: {
          'exam_id': '$_semesterId',
          'class_id': '$_classId',
          'section_id': '$_sectionId',
          'subject_id': '$_subjectId',
        },
      );
      if (!mounted) {
        return;
      }
      for (final controller in _la1Controllers.values) {
        controller.dispose();
      }
      for (final controller in _la2Controllers.values) {
        controller.dispose();
      }
      for (final controller in _commentControllers.values) {
        controller.dispose();
      }
      _la1Controllers.clear();
      _la2Controllers.clear();
      _commentControllers.clear();
      final students = (data['students'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      for (final student in students) {
        final id = (student['student_id'] as num).toInt();
        _la1Controllers[id] = TextEditingController(text: _fmt(student['la1']));
        _la2Controllers[id] = TextEditingController(text: _fmt(student['la2']));
        _commentControllers[id] = TextEditingController(
          text: student['comment']?.toString() ?? '',
        );
      }
      setState(() {
        _roster = data;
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
        'admin/marks',
        data: {
          'exam_id': _semesterId,
          'class_id': _classId,
          'section_id': _sectionId,
          'subject_id': _subjectId,
          'entries': [
            for (final student in _students)
              {
                'student_id': student['student_id'],
                'la1':
                    double.tryParse(
                      _la1Controllers[(student['student_id'] as num).toInt()]
                              ?.text ??
                          '',
                    ) ??
                    0,
                'la2':
                    double.tryParse(
                      _la2Controllers[(student['student_id'] as num).toInt()]
                              ?.text ??
                          '',
                    ) ??
                    0,
                'comment':
                    _commentControllers[(student['student_id'] as num).toInt()]
                        ?.text ??
                    '',
              },
          ],
        },
      );
      _showSnack('تم حفظ الدرجات.');
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _setApproval(bool approve) async {
    try {
      await widget.apiClient.postMap(
        'admin/marks/${approve ? 'approve' : 'disapprove'}',
        data: {
          'exam_id': _semesterId,
          'class_id': _classId,
          'section_id': _sectionId,
          'subject_id': _subjectId,
        },
      );
      _showSnack(approve ? 'تم اعتماد الدرجات.' : 'تم إلغاء الاعتماد.');
      _loadRoster();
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
      appBar: AppBar(title: const Text('استمارة الدرجات')),
      body: _pickupsLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildSemesterPicker(),
                const SizedBox(height: 14),
                _buildClassPicker(),
                const SizedBox(height: 14),
                _buildSectionPicker(),
                const SizedBox(height: 14),
                _buildSubjectPicker(),
                const SizedBox(height: 16),
                if (!_targetReady)
                  const DetailCard(
                    title: 'اختر الفترة والصف والفصل والمادة لعرض الدرجات.',
                  )
                else if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  _buildRoster(),
              ],
            ),
    );
  }

  Widget _picker<T>(
    String label,
    List<Map<String, dynamic>> items,
    T? value, {
    required void Function(T?) onChanged,
    String Function(Map<String, dynamic> item)? labelOf,
  }) {
    return DropdownButtonFormField<T?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final item in items)
          DropdownMenuItem<T?>(
            value: (item['id'] as num).toInt() as T,
            child: Text(labelOf?.call(item) ?? item['name']?.toString() ?? ''),
          ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildSemesterPicker() {
    return _picker<int>(
      'الفترة الزمنية',
      _semesters,
      _semesterId,
      onChanged: (value) {
        setState(() => _semesterId = value);
        _loadRoster();
      },
    );
  }

  Widget _buildClassPicker() {
    return _picker<int>(
      'الصف',
      _classes,
      _classId,
      onChanged: (value) async {
        setState(() {
          _classId = value;
          _sectionId = null;
          _subjectId = null;
          _roster = const {};
          _students = const [];
        });
        await _loadSections();
        await _loadSubjects();
        _loadRoster();
      },
    );
  }

  Widget _buildSectionPicker() {
    return _picker<int>(
      'الفصل',
      _sections,
      _sectionId,
      onChanged: (value) {
        setState(() => _sectionId = value);
        _loadRoster();
      },
    );
  }

  Widget _buildSubjectPicker() {
    return _picker<int>(
      'المادة الدراسية',
      _subjects,
      _subjectId,
      labelOf: (item) {
        final la1 = item['la1'];
        final la2 = item['la2'];
        final base = item['name']?.toString() ?? '';
        if (la1 is num && la2 is num) {
          return '$base (${_fmt(la1)} + ${_fmt(la2)})';
        }
        return base;
      },
      onChanged: (value) {
        setState(() => _subjectId = value);
        _loadRoster();
      },
    );
  }

  Widget _buildRoster() {
    final subject = _subjectInfo;
    final approved = _roster['approved'] == true;
    final examName = (_roster['exam'] is Map)
        ? ((_roster['exam'] as Map)['name']?.toString() ?? '')
        : '';
    final max1 = _fmt(subject['la1']);
    final max2 = _fmt(subject['la2']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailCard(
          title: subject['name']?.toString() ?? '',
          subtitle: examName,
          trailing: approved ? 'معتمد' : 'غير معتمد',
        ),
        if (_students.isEmpty)
          const DetailCard(title: 'لا يوجد طلاب في هذا الفصل.'),
        for (final student in _students)
          _ReportMarkRow(
            student: student,
            max1: max1,
            max2: max2,
            hasSecondPart: _hasSecondPart,
            la1Controller:
                _la1Controllers[(student['student_id'] as num).toInt()]!,
            la2Controller:
                _la2Controllers[(student['student_id'] as num).toInt()]!,
            commentController:
                _commentControllers[(student['student_id'] as num).toInt()]!,
          ),
        if (_students.isNotEmpty) ...[
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'جار الحفظ...' : 'حفظ الدرجات'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _setApproval(!approved),
            child: Text(approved ? 'إلغاء الاعتماد' : 'اعتماد الدرجات'),
          ),
        ],
      ],
    );
  }
}

class _ReportMarkRow extends StatefulWidget {
  const _ReportMarkRow({
    required this.student,
    required this.max1,
    required this.max2,
    required this.hasSecondPart,
    required this.la1Controller,
    required this.la2Controller,
    required this.commentController,
  });

  final Map<String, dynamic> student;
  final String max1;
  final String max2;
  final bool hasSecondPart;
  final TextEditingController la1Controller;
  final TextEditingController la2Controller;
  final TextEditingController commentController;

  @override
  State<_ReportMarkRow> createState() => _ReportMarkRowState();
}

class _ReportMarkRowState extends State<_ReportMarkRow> {
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.student['name']?.toString() ?? '',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.la1Controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: 'الحضور والمشاركة',
                      hintText: 'من ${widget.max1}',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (widget.hasSecondPart) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: widget.la2Controller,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        labelText: 'الإمتحان',
                        hintText: 'من ${widget.max2}',
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: widget.commentController,
              decoration: const InputDecoration(
                labelText: 'ملاحظة',
                isDense: true,
                border: OutlineInputBorder(),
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
