import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// Admin: online multiple-choice exams (`admin/online-exams`).
class AdminExamsScreen extends StatefulWidget {
  const AdminExamsScreen({super.key});

  @override
  State<AdminExamsScreen> createState() => _AdminExamsScreenState();
}

class _AdminExamsScreenState extends State<AdminExamsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _exams = [];
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiV1.get('admin/online-exams');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _exams = listOf(res['exams']);
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _open(int? id) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => AdminExamScreen(examId: id)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filter == 'all' ? _exams : _exams.where((e) => e['status'] == _filter).toList();
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('الامتحانات الإلكترونية'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SelaColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _open(null),
        icon: const Icon(Icons.add_rounded),
        label: Text('امتحان جديد', style: selaText(15, weight: FontWeight.w700, color: Colors.white)),
      ),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                children: [
                  Row(children: [
                    for (final f in const [('all', 'الكل'), ('published', 'منشورة'), ('draft', 'مسودات')]) ...[
                      _chip(f.$2, _filter == f.$1, () => setState(() => _filter = f.$1)),
                      const SizedBox(width: 8),
                    ],
                  ]),
                  const SizedBox(height: 14),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 60),
                      child: SelaStatus(emptyText: 'لا توجد امتحانات بعد', emptyIcon: Icons.assignment_outlined),
                    ),
                  for (final e in list) ...[_card(e), const SizedBox(height: 10)],
                ],
              ),
            ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? SelaColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: on ? null : Border.all(color: SelaColors.border),
          ),
          child: Text(label, style: selaText(13, weight: FontWeight.w700, color: on ? Colors.white : SelaColors.text2)),
        ),
      );

  Widget _card(Map<String, dynamic> e) {
    final published = e['status'] == 'published';
    final sub = [nameOf(e['subject']), nameOf(e['class'])].where((s) => s.isNotEmpty).join(' · ');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _open(idOf(e)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: SelaColors.border)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e['title']?.toString() ?? '', style: selaText(16, weight: FontWeight.w700)),
                if (sub.isNotEmpty) Text(sub, style: selaText(13, color: SelaColors.muted)),
                const SizedBox(height: 4),
                Text(
                  published ? 'سلّم ${e['submitted'] ?? 0} طالب · ${e['question_count'] ?? 0} أسئلة' : '${e['question_count'] ?? 0} أسئلة',
                  style: selaText(12, color: SelaColors.muted),
                ),
              ]),
            ),
            published
                ? const SelaPill('منشور', fg: SelaColors.okFg, bg: SelaColors.okBg)
                : const SelaPill('مسودة', fg: SelaColors.warnFg, bg: SelaColors.warnBg),
          ]),
        ),
      ),
    );
  }
}

/// One exam: create or edit its settings, manage questions, publish, and open results.
class AdminExamScreen extends StatefulWidget {
  final int? examId;
  const AdminExamScreen({super.key, this.examId});

  @override
  State<AdminExamScreen> createState() => _AdminExamScreenState();
}

class _AdminExamScreenState extends State<AdminExamScreen> {
  int? _id;
  bool _loading = false;
  bool _busy = false;
  String? _error;
  Map<String, dynamic> _detail = {};

  @override
  void initState() {
    super.initState();
    _id = widget.examId;
    if (_id != null) _load();
  }

  Map<String, dynamic> get _exam => _detail['exam'] is Map ? Map<String, dynamic>.from(_detail['exam']) : {};
  bool get _locked => _detail['locked'] == true;
  bool get _published => _exam['status'] == 'published';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiV1.get('admin/online-exams/$_id');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _detail = res;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  /// Runs a call that returns the exam detail and shows it.
  Future<bool> _run(Future<Map<String, dynamic>> Function() call, {String? done}) async {
    setState(() => _busy = true);
    try {
      final res = await call();
      if (!mounted) return false;
      setState(() {
        _busy = false;
        if (res['exam'] is Map) {
          _detail = res;
          _id = idOf(Map<String, dynamic>.from(res['exam']));
        }
      });
      if (done != null) selaToast(context, done);
      return true;
    } on ApiError catch (e) {
      if (!mounted) return false;
      setState(() => _busy = false);
      final more = e.details.isEmpty ? '' : '\n• ${e.details.join('\n• ')}';
      selaToast(context, '${e.message}$more', error: true);
      return false;
    }
  }

  Future<void> _editSettings() async {
    final body = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => ExamSettingsScreen(exam: _id == null ? null : _exam, locked: _locked)),
    );
    if (body == null) return;
    await _run(() => _id == null ? ApiV1.post('admin/online-exams', body) : ApiV1.put('admin/online-exams/$_id', body),
        done: 'تم الحفظ');
  }

  Future<void> _editQuestion([Map<String, dynamic>? q]) async {
    final body = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SelaColors.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _QuestionSheet(question: q, limits: _detail['limits'] is Map ? Map<String, dynamic>.from(_detail['limits']) : const {}),
    );
    if (body == null) return;
    if (body['_delete'] == true) {
      await _run(() => ApiV1.delete('admin/online-exams/$_id/questions/${q!['id']}'), done: 'تم حذف السؤال');
    } else if (q == null) {
      await _run(() => ApiV1.post('admin/online-exams/$_id/questions', body));
    } else {
      await _run(() => ApiV1.put('admin/online-exams/$_id/questions/${q['id']}', body));
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف الامتحان؟', style: selaText(17, weight: FontWeight.w700)),
        content: Text('يُحذف الامتحان وأسئلته ونتائجه نهائياً.', style: selaText(14, color: SelaColors.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: selaText(14, color: SelaColors.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('حذف', style: selaText(14, weight: FontWeight.w700, color: SelaColors.badFg))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiV1.delete('admin/online-exams/$_id');
      if (mounted) Navigator.pop(context);
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_id == null) {
      // New exam: start with the settings form.
      return Scaffold(
        backgroundColor: SelaColors.bg,
        appBar: selaAppBar('امتحان جديد'),
        body: _busy
            ? const SelaStatus(loading: true)
            : const SelaStatus(emptyText: 'ابدأ بإعدادات الامتحان، ثم أضف الأسئلة.', emptyIcon: Icons.edit_note_rounded),
        bottomNavigationBar: SelaBottomBar(label: 'إعدادات الامتحان', onPressed: _editSettings),
      );
    }
    final problems = [for (final p in (_detail['problems'] as List? ?? const [])) p.toString()];
    final questions = listOf(_detail['questions']);
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar(_exam['title']?.toString() ?? 'الامتحان', subtitle: nameOf(_exam['subject']), actions: [
        if (_detail.isNotEmpty)
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'copy') _run(() => ApiV1.post('admin/online-exams/$_id/copy'), done: 'تم إنشاء نسخة مسودة');
              if (v == 'delete') _delete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'copy', child: Text('نسخ الامتحان', style: selaText(14))),
              PopupMenuItem(value: 'delete', child: Text('حذف', style: selaText(14, color: SelaColors.badFg))),
            ],
          ),
      ]),
      bottomNavigationBar: _detail.isEmpty
          ? null
          : SelaBottomBar(
              label: _published ? 'إلغاء النشر' : 'نشر الامتحان',
              caption: _published ? null : (problems.isEmpty ? 'سيظهر للطلاب في موعده' : 'أكمل ما يلي قبل النشر'),
              busy: _busy,
              onPressed: _published
                  ? () => _run(() => ApiV1.post('admin/online-exams/$_id/unpublish'), done: 'أصبح الامتحان مسودة')
                  : problems.isEmpty
                      ? () => _run(() => ApiV1.post('admin/online-exams/$_id/publish'), done: 'تم نشر الامتحان')
                      : null,
            ),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  _summary(),
                  if (problems.isNotEmpty && !_published) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: SelaColors.warnBg, borderRadius: BorderRadius.circular(16)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final p in problems) Text('• $p', style: selaText(13, color: SelaColors.warnFg, height: 1.7)),
                      ]),
                    ),
                  ],
                  if (_published || toNum(_exam['started']) > 0) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminExamResultsScreen(examId: _id!))),
                      icon: const Icon(Icons.bar_chart_rounded, color: SelaColors.primary),
                      label: Text('النتائج (${_exam['submitted'] ?? 0} سلّموا)',
                          style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: SelaColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(child: Text('الأسئلة (${questions.length})', style: selaText(15, weight: FontWeight.w700))),
                    if (!_locked)
                      TextButton.icon(
                        onPressed: _busy ? null : () => _editQuestion(),
                        icon: const Icon(Icons.add_rounded, color: SelaColors.primary, size: 20),
                        label: Text('سؤال جديد', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
                      ),
                  ]),
                  if (_locked)
                    Text('بدأ الطلاب الامتحان، لذلك لا يمكن تعديل الأسئلة.', style: selaText(12, color: SelaColors.muted)),
                  const SizedBox(height: 8),
                  for (final q in questions) ...[_questionTile(q), const SizedBox(height: 8)],
                ],
              ),
            ),
    );
  }

  Widget _summary() {
    final e = _exam;
    final facts = <(String, String)>[
      ('الصف', [nameOf(e['class']), nameOf(e['section'])].where((s) => s.isNotEmpty).join(' · ')),
      ('من', e['available_from']?.toString() ?? ''),
      ('إلى', e['available_to']?.toString() ?? ''),
      ('المدة', e['duration_label']?.toString() ?? ''),
      ('النجاح', '${e['pass_percent'] ?? ''}%'),
    ];
    return SelaCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Column(children: [
        for (final f in facts)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 64, child: Text(f.$1, style: selaText(13, color: SelaColors.muted))),
              Expanded(child: Text(f.$2, style: selaText(14, weight: FontWeight.w600))),
            ]),
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: _busy ? null : _editSettings,
            child: Text('تعديل الإعدادات', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
          ),
        ),
      ]),
    );
  }

  Widget _questionTile(Map<String, dynamic> q) {
    final options = listOf(q['options']);
    final hasCorrect = options.any((o) => o['is_correct'] == true);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _locked || _busy ? null : () => _editQuestion(q),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: SelaColors.border)),
          child: Row(children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: SelaColors.tint,
              child: Text('${q['number'] ?? ''}', style: selaText(12, weight: FontWeight.w700, color: SelaColors.primary)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q['body']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: selaText(14, weight: FontWeight.w600)),
                Text('${options.length} خيارات · ${money(toNum(q['marks']))} درجة', style: selaText(12, color: SelaColors.muted)),
              ]),
            ),
            if (!hasCorrect) const SelaPill('بدون إجابة صحيحة', fg: SelaColors.badFg, bg: SelaColors.badBg),
          ]),
        ),
      ),
    );
  }
}

/// Exam settings form. Pops the exam body for `POST`/`PUT admin/online-exams`.
class ExamSettingsScreen extends StatefulWidget {
  final Map<String, dynamic>? exam;
  final bool locked;
  const ExamSettingsScreen({super.key, this.exam, this.locked = false});

  @override
  State<ExamSettingsScreen> createState() => _ExamSettingsScreenState();
}

class _ExamSettingsScreenState extends State<ExamSettingsScreen> {
  late final _title = TextEditingController(text: widget.exam?['title']?.toString() ?? '');
  late final _instructions = TextEditingController(text: widget.exam?['instructions']?.toString() ?? '');
  late final _duration = TextEditingController(text: widget.exam?['duration_minutes']?.toString() ?? '30');
  late final _pass = TextEditingController(text: widget.exam?['pass_percent']?.toString() ?? '50');
  int? _classId, _sectionId = 0, _subjectId;
  DateTime? _from, _to;
  String _showResult = 'now';
  String _showAnswers = 'after_close';
  bool _shuffle = true;

  List<Map<String, dynamic>> _classes = [], _sections = [], _subjects = [];

  @override
  void initState() {
    super.initState();
    final e = widget.exam;
    if (e != null) {
      _classId = e['class'] is Map ? idOf(Map<String, dynamic>.from(e['class'])) : null;
      _sectionId = e['section'] is Map ? idOf(Map<String, dynamic>.from(e['section'])) ?? 0 : 0;
      _subjectId = e['subject'] is Map ? idOf(Map<String, dynamic>.from(e['subject'])) : null;
      _from = DateTime.tryParse(e['available_from']?.toString() ?? '');
      _to = DateTime.tryParse(e['available_to']?.toString() ?? '');
      _showResult = e['show_result']?.toString() ?? 'now';
      _showAnswers = e['show_answers']?.toString() ?? 'after_close';
      _shuffle = e['shuffle_questions'] == true;
    } else {
      final now = DateTime.now();
      _from = DateTime(now.year, now.month, now.day + 1, 9);
      _to = DateTime(now.year, now.month, now.day + 1, 11);
    }
    _loadClasses();
    if (_classId != null) _loadForClass(_classId!);
  }

  Future<void> _loadClasses() async {
    try {
      final res = await ApiV1.get('admin/classes');
      if (mounted) setState(() => _classes = listOf(res['classes']));
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  Future<void> _loadForClass(int classId) async {
    try {
      final r = await Future.wait([
        ApiV1.get('admin/sections', query: {'class_id': '$classId'}),
        ApiV1.get('admin/subjects', query: {'class_id': '$classId'}),
      ]);
      if (!mounted) return;
      setState(() {
        _sections = listOf(r[0]['sections']);
        _subjects = listOf(r[1]['subjects']);
      });
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  String _fmt(DateTime? d) => d == null
      ? ''
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
          '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<DateTime?> _pickDateTime(DateTime? initial) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (d == null || !mounted) return null;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial ?? now));
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  bool get _ready =>
      _title.text.trim().isNotEmpty && _classId != null && _subjectId != null && _from != null && _to != null && _to!.isAfter(_from!);

  void _save() {
    Navigator.pop(context, {
      'title': _title.text.trim(),
      'instructions': _instructions.text.trim(),
      'class_id': _classId,
      'section_id': _sectionId ?? 0,
      'subject_id': _subjectId,
      'available_from': _fmt(_from),
      'available_to': _fmt(_to),
      'duration_minutes': int.tryParse(_duration.text) ?? 0,
      'pass_percent': int.tryParse(_pass.text) ?? 50,
      'shuffle_questions': _shuffle,
      'shuffle_options': _shuffle,
      'show_result': _showResult,
      'show_answers': _showAnswers,
    });
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.primary, width: 2)),
      );

  Widget _dropdown(String label, int? value, List<Map<String, dynamic>> items, String kind, ValueChanged<int?>? onChanged,
      {Map<int, String> extra = const {}}) {
    final entries = <int, String>{...extra, for (final i in items) if (idOf(i, kind) != null) idOf(i, kind)!: nameOf(i)};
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
    const gap = SizedBox(height: 14);
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar(widget.exam == null ? 'امتحان جديد' : 'إعدادات الامتحان'),
      bottomNavigationBar: SelaBottomBar(label: 'حفظ', onPressed: _ready ? _save : null),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          TextField(controller: _title, onChanged: (_) => setState(() {}), style: selaText(15), decoration: _dec('عنوان الامتحان')),
          gap,
          _dropdown('الصف', _classId, _classes, 'class', widget.locked
              ? null
              : (v) {
                  setState(() {
                    _classId = v;
                    _sectionId = 0;
                    _subjectId = null;
                    _sections = [];
                    _subjects = [];
                  });
                  if (v != null) _loadForClass(v);
                }),
          gap,
          _dropdown('الشعبة', _sectionId, _sections, 'section', widget.locked ? null : (v) => setState(() => _sectionId = v),
              extra: const {0: 'كل الشُّعب'}),
          gap,
          _dropdown('المادة', _subjectId, _subjects, 'subject', widget.locked ? null : (v) => setState(() => _subjectId = v)),
          gap,
          Row(children: [
            Expanded(child: _dateField('يبدأ', _from, (d) => setState(() => _from = d))),
            const SizedBox(width: 10),
            Expanded(child: _dateField('ينتهي', _to, (d) => setState(() => _to = d))),
          ]),
          gap,
          Row(children: [
            Expanded(
                child: TextField(
                    controller: _duration, keyboardType: TextInputType.number, style: selaText(15), decoration: _dec('المدة (دقيقة)'))),
            const SizedBox(width: 10),
            Expanded(
                child: TextField(
                    controller: _pass, keyboardType: TextInputType.number, style: selaText(15), decoration: _dec('النجاح %'))),
          ]),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _showResult,
            decoration: _dec('إظهار النتيجة للطالب'),
            items: [
              DropdownMenuItem(value: 'now', child: Text('فور التسليم', style: selaText(15))),
              DropdownMenuItem(value: 'after_close', child: Text('بعد انتهاء الموعد', style: selaText(15))),
            ],
            onChanged: (v) => setState(() => _showResult = v ?? 'now'),
          ),
          gap,
          DropdownButtonFormField<String>(
            initialValue: _showAnswers,
            decoration: _dec('إظهار الإجابات الصحيحة'),
            items: [
              DropdownMenuItem(value: 'never', child: Text('لا تظهر', style: selaText(15))),
              DropdownMenuItem(value: 'after_close', child: Text('بعد انتهاء الموعد', style: selaText(15))),
              DropdownMenuItem(value: 'now', child: Text('فور التسليم', style: selaText(15))),
            ],
            onChanged: (v) => setState(() => _showAnswers = v ?? 'after_close'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _shuffle,
            activeThumbColor: SelaColors.primary,
            onChanged: (v) => setState(() => _shuffle = v),
            title: Text('ترتيب عشوائي للأسئلة والخيارات', style: selaText(14, weight: FontWeight.w600)),
          ),
          gap,
          TextField(controller: _instructions, minLines: 2, maxLines: 6, style: selaText(14), decoration: _dec('تعليمات (اختياري)')),
        ],
      ),
    );
  }

  Widget _dateField(String label, DateTime? value, ValueChanged<DateTime> onPicked) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final d = await _pickDateTime(value);
          if (d != null) onPicked(d);
        },
        child: InputDecorator(
          decoration: _dec(label),
          child: Text(_fmt(value), textDirection: TextDirection.ltr, textAlign: TextAlign.right, style: selaText(14)),
        ),
      );
}

/// Add or edit one question. Pops the question body, or `{'_delete': true}`.
class _QuestionSheet extends StatefulWidget {
  final Map<String, dynamic>? question;
  final Map<String, dynamic> limits;
  const _QuestionSheet({this.question, this.limits = const {}});

  @override
  State<_QuestionSheet> createState() => _QuestionSheetState();
}

class _QuestionSheetState extends State<_QuestionSheet> {
  late final _body = TextEditingController(text: widget.question?['body']?.toString() ?? '');
  late final _marks = TextEditingController(text: money(toNum(widget.question?['marks'] ?? 1)));
  late final List<TextEditingController> _options;
  int _correct = -1;

  int get _min => int.tryParse(widget.limits['min_options']?.toString() ?? '') ?? 2;
  int get _max => int.tryParse(widget.limits['max_options']?.toString() ?? '') ?? 6;

  @override
  void initState() {
    super.initState();
    final opts = listOf(widget.question?['options']);
    _options = opts.isEmpty
        ? [TextEditingController(), TextEditingController(), TextEditingController()]
        : [for (final o in opts) TextEditingController(text: o['body']?.toString() ?? '')];
    _correct = opts.indexWhere((o) => o['is_correct'] == true);
  }

  bool get _ready =>
      _body.text.trim().isNotEmpty &&
      _options.where((c) => c.text.trim().isNotEmpty).length >= _min &&
      _correct >= 0 &&
      _correct < _options.length &&
      _options[_correct].text.trim().isNotEmpty;

  void _save() {
    final options = <String>[];
    var correct = -1;
    for (var i = 0; i < _options.length; i++) {
      final t = _options[i].text.trim();
      if (t.isEmpty) continue;
      if (i == _correct) correct = options.length;
      options.add(t);
    }
    Navigator.pop(context, {
      'body': _body.text.trim(),
      'marks': toNum(_marks.text) > 0 ? toNum(_marks.text) : 1,
      'options': options,
      'correct': correct,
      'explanation': widget.question?['explanation']?.toString() ?? '',
    });
  }

  @override
  Widget build(BuildContext context) {
    final dec = InputDecoration(
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.primary, width: 2)),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(widget.question == null ? 'سؤال جديد' : 'تعديل السؤال', style: selaText(18, weight: FontWeight.w700))),
                if (widget.question != null)
                  IconButton(
                    tooltip: 'حذف السؤال',
                    onPressed: () => Navigator.pop(context, {'_delete': true}),
                    icon: const Icon(Icons.delete_outline_rounded, color: SelaColors.badFg),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                  controller: _body,
                  minLines: 2,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                  style: selaText(15),
                  decoration: dec.copyWith(hintText: 'نص السؤال')),
              const SizedBox(height: 12),
              Text('الخيارات، واختر الإجابة الصحيحة', style: selaText(13, color: SelaColors.muted)),
              const SizedBox(height: 8),
              for (var i = 0; i < _options.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    IconButton(
                      tooltip: 'الإجابة الصحيحة',
                      onPressed: () => setState(() => _correct = i),
                      icon: Icon(_correct == i ? Icons.check_circle_rounded : Icons.circle_outlined,
                          color: _correct == i ? SelaColors.okFg : SelaColors.disabled),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _options[i],
                        onChanged: (_) => setState(() {}),
                        style: selaText(14),
                        decoration: dec.copyWith(hintText: 'الخيار ${i + 1}', isDense: true),
                      ),
                    ),
                    if (_options.length > _min)
                      IconButton(
                        tooltip: 'إزالة',
                        onPressed: () => setState(() {
                          _options.removeAt(i).dispose();
                          if (_correct == i) {
                            _correct = -1;
                          } else if (_correct > i) {
                            _correct--;
                          }
                        }),
                        icon: const Icon(Icons.remove_circle_outline_rounded, color: SelaColors.muted),
                      ),
                  ]),
                ),
              if (_options.length < _max)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _options.add(TextEditingController())),
                    icon: const Icon(Icons.add_rounded, color: SelaColors.primary),
                    label: Text('خيار آخر', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
                  ),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: 140,
                child: TextField(
                    controller: _marks,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: selaText(14),
                    decoration: dec.copyWith(labelText: 'الدرجة', isDense: true)),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _ready ? _save : null,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: SelaColors.primary,
                    disabledBackgroundColor: SelaColors.disabled,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text('حفظ السؤال', style: selaText(15, weight: FontWeight.w700, color: _ready ? Colors.white : SelaColors.text2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Results of one exam: summary and each student's attempt.
class AdminExamResultsScreen extends StatefulWidget {
  final int examId;
  const AdminExamResultsScreen({super.key, required this.examId});

  @override
  State<AdminExamResultsScreen> createState() => _AdminExamResultsScreenState();
}

class _AdminExamResultsScreenState extends State<AdminExamResultsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiV1.get('admin/online-exams/${widget.examId}/results');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _data = res;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _reset(Map<String, dynamic> a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إعادة المحاولة؟', style: selaText(17, weight: FontWeight.w700)),
        content: Text('تُحذف إجابات ${a['student_name'] ?? 'الطالب'} ويستطيع دخول الامتحان من جديد.',
            style: selaText(14, color: SelaColors.muted, height: 1.6)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: selaText(14, color: SelaColors.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('إعادة', style: selaText(14, weight: FontWeight.w700, color: SelaColors.badFg))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiV1.delete('admin/online-exams/${widget.examId}/attempts/${a['id']}');
      _load();
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exam = _data['exam'];
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('النتائج', subtitle: exam is Map ? exam['title']?.toString() : null),
      body: _loading || _error != null ? SelaStatus(loading: _loading, error: _error, onRetry: _load) : _body(),
    );
  }

  Widget _body() {
    final s = _data['summary'] is Map ? _data['summary'] as Map : const {};
    final attempts = listOf(_data['attempts']);
    return RefreshIndicator(
      color: SelaColors.primary,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SelaCard(
            radius: 22,
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('المتوسط', style: selaText(13, color: SelaColors.muted)),
                  Text('${money(toNum(s['average']))}%', style: selaText(32, weight: FontWeight.w700, color: SelaColors.primary)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('نجح ${s['passed'] ?? 0} من ${s['submitted'] ?? 0}', style: selaText(14, weight: FontWeight.w700)),
                if (toNum(s['in_progress']) > 0) Text('${s['in_progress']} لم يسلّموا بعد', style: selaText(12, color: SelaColors.muted)),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          if (attempts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: SelaStatus(emptyText: 'لم يبدأ أي طالب بعد', emptyIcon: Icons.hourglass_empty_rounded),
            )
          else
            SelaCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (var i = 0; i < attempts.length; i++)
                  InkWell(
                    onLongPress: () => _reset(attempts[i]),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
                      child: Row(children: [
                        Expanded(child: Text(attempts[i]['student_name']?.toString() ?? '', style: selaText(15, weight: FontWeight.w600))),
                        if (attempts[i]['status'] != 'submitted')
                          const SelaPill('يجيب الآن', fg: SelaColors.warnFg, bg: SelaColors.warnBg)
                        else ...[
                          Text('${money(toNum(attempts[i]['percent']))}%', style: selaText(15, weight: FontWeight.w700)),
                          const SizedBox(width: 8),
                          Icon(attempts[i]['passed'] == true ? Icons.check_circle_rounded : Icons.cancel_rounded,
                              size: 18, color: attempts[i]['passed'] == true ? SelaColors.okFg : SelaColors.badFg),
                        ],
                      ]),
                    ),
                  ),
              ]),
            ),
          if (attempts.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('اضغط مطولاً على طالب لإعادة محاولته.', style: selaText(12, color: SelaColors.muted)),
          ],
        ],
      ),
    );
  }
}
