import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// Admin: report-card marks of one subject for a class section and semester, the website's way:
/// two parts per student (la1 / la2, capped by the subject's maxima) and a comment.
/// API: `GET admin/semesters`, `admin/classes`, `admin/sections`, `admin/subjects`,
/// `GET admin/marks` (roster) and `PUT admin/marks` (save).
class MarksScreen extends StatefulWidget {
  const MarksScreen({super.key});

  @override
  State<MarksScreen> createState() => _MarksScreenState();
}

class _MarksScreenState extends State<MarksScreen> {
  List<Map<String, dynamic>> _semesters = [], _classes = [], _sections = [], _subjects = [];
  int? _examId, _classId, _sectionId, _subjectId;
  bool _loadingOptions = true;
  bool _loadingRoster = false;
  bool _saving = false;
  String? _error;
  Map<String, dynamic>? _roster;
  final Map<int, List<TextEditingController>> _inputs = {};

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _disposeInputs();
    super.dispose();
  }

  void _disposeInputs() {
    for (final list in _inputs.values) {
      for (final c in list) {
        c.dispose();
      }
    }
    _inputs.clear();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _loadingOptions = true;
      _error = null;
    });
    try {
      final r = await Future.wait([ApiV1.get('admin/semesters'), ApiV1.get('admin/classes')]);
      if (!mounted) return;
      setState(() {
        _semesters = listOf(r[0]['semesters']);
        _classes = listOf(r[1]['classes']);
        _examId = _semesters.isEmpty ? null : idOf(_semesters.last);
        _loadingOptions = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
        _error = e.message;
      });
    }
  }

  Future<void> _pickClass(int? id) async {
    setState(() {
      _classId = id;
      _sectionId = null;
      _subjectId = null;
      _sections = [];
      _subjects = [];
      _roster = null;
    });
    if (id == null) return;
    try {
      final r = await Future.wait([
        ApiV1.get('admin/sections', query: {'class_id': '$id'}),
        ApiV1.get('admin/subjects', query: {'class_id': '$id'}),
      ]);
      if (!mounted) return;
      setState(() {
        _sections = listOf(r[0]['sections']);
        _subjects = listOf(r[1]['subjects']);
        // A class without sections uses section 0.
        if (_sections.isEmpty) _sectionId = 0;
        if (_sections.length == 1) _sectionId = idOf(_sections.first);
      });
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  bool get _ready => _examId != null && _classId != null && _sectionId != null && _subjectId != null;

  Future<void> _loadRoster() async {
    if (!_ready) return;
    setState(() {
      _loadingRoster = true;
      _roster = null;
    });
    try {
      final res = await ApiV1.get('admin/marks', query: {
        'exam_id': '$_examId',
        'class_id': '$_classId',
        'section_id': '$_sectionId',
        'subject_id': '$_subjectId',
      });
      if (!mounted) return;
      _disposeInputs();
      for (final s in listOf(res['students'])) {
        final id = idOf(s, 'student') ?? 0;
        _inputs[id] = [
          TextEditingController(text: _num(s['la1'])),
          TextEditingController(text: _num(s['la2'])),
          TextEditingController(text: s['comment']?.toString() ?? ''),
        ];
      }
      setState(() {
        _roster = res;
        _loadingRoster = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _loadingRoster = false);
      selaToast(context, e.message, error: true);
    }
  }

  String _num(dynamic v) {
    final n = toNum(v);
    return n == 0 ? '' : money(n).replaceAll(',', '');
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final res = await ApiV1.put('admin/marks', {
        'exam_id': _examId,
        'class_id': _classId,
        'section_id': _sectionId,
        'subject_id': _subjectId,
        'entries': [
          for (final e in _inputs.entries)
            {
              'student_id': e.key,
              'la1': toNum(e.value[0].text),
              'la2': toNum(e.value[1].text),
              'comment': e.value[2].text.trim(),
            }
        ],
      });
      if (!mounted) return;
      setState(() => _saving = false);
      selaToast(context, 'تم حفظ درجات ${res['saved'] ?? 0} طالب');
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      selaToast(context, e.message, error: true);
    }
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.primary, width: 2)),
      );

  Widget _dropdown(String label, int? value, List<Map<String, dynamic>> items, ValueChanged<int?> onChanged) {
    final entries = {for (final i in items) if (idOf(i) != null) idOf(i)!: nameOf(i)};
    return DropdownButtonFormField<int>(
      initialValue: entries.containsKey(value) ? value : null,
      isExpanded: true,
      decoration: _dec(label),
      items: [for (final e in entries.entries) DropdownMenuItem(value: e.key, child: Text(e.value, style: selaText(15)))],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final approved = _roster?['approved'] == true;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('رصد الدرجات'),
      bottomNavigationBar: _roster == null || _inputs.isEmpty
          ? null
          : SelaBottomBar(
              label: 'حفظ الدرجات',
              caption: approved ? 'هذه الدرجات معتمدة. أي تعديل يُحفظ كما هو.' : null,
              busy: _saving,
              onPressed: _save,
            ),
      body: _loadingOptions || _error != null
          ? SelaStatus(loading: _loadingOptions, error: _error, onRetry: _loadOptions)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                _dropdown('الفترة', _examId, _semesters, (v) => setState(() {
                      _examId = v;
                      _roster = null;
                    })),
                const SizedBox(height: 12),
                _dropdown('الصف', _classId, _classes, _pickClass),
                if (_sections.length > 1) ...[
                  const SizedBox(height: 12),
                  _dropdown('الشعبة', _sectionId, _sections, (v) => setState(() {
                        _sectionId = v;
                        _roster = null;
                      })),
                ],
                const SizedBox(height: 12),
                _dropdown('المادة', _subjectId, _subjects, (v) => setState(() {
                      _subjectId = v;
                      _roster = null;
                    })),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: _ready && !_loadingRoster ? _loadRoster : null,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: SelaColors.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('عرض الطلاب', style: selaText(15, weight: FontWeight.w700, color: SelaColors.primary)),
                  ),
                ),
                const SizedBox(height: 16),
                if (_loadingRoster) const Padding(padding: EdgeInsets.all(32), child: SelaStatus(loading: true)),
                if (_roster != null) ..._rosterRows(),
              ],
            ),
    );
  }

  List<Widget> _rosterRows() {
    final subject = _roster!['subject'] is Map ? _roster!['subject'] as Map : const {};
    final max1 = toNum(subject['la1']), max2 = toNum(subject['la2']);
    final students = listOf(_roster!['students']);
    if (students.isEmpty) {
      return const [SelaStatus(emptyText: 'لا يوجد طلاب في هذه الشعبة', emptyIcon: Icons.people_outline_rounded)];
    }
    return [
      Text('الجزء الأول من ${money(max1)} · الجزء الثاني من ${money(max2)}', style: selaText(13, color: SelaColors.muted)),
      const SizedBox(height: 8),
      for (final s in students) ...[
        _studentCard(s, max1, max2),
        const SizedBox(height: 8),
      ],
    ];
  }

  Widget _studentCard(Map<String, dynamic> s, double max1, double max2) {
    final c = _inputs[idOf(s, 'student') ?? 0];
    if (c == null) return const SizedBox.shrink();
    final numbers = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
    return SelaCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(s['name']?.toString() ?? '', style: selaText(15, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: c[0],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: numbers,
              style: selaText(15),
              decoration: _dec('الأول / ${money(max1)}'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: c[1],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: numbers,
              style: selaText(15),
              decoration: _dec('الثاني / ${money(max2)}'),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        TextField(controller: c[2], style: selaText(14), decoration: _dec('ملاحظة (اختياري)')),
      ]),
    );
  }
}
