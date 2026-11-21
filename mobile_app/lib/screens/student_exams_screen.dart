import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// Student: online multiple-choice exams.
/// API: `GET student/online-exams` -> `{server_time, exams: [exam + {question_count, state, attempt}]}`.
class StudentExamsScreen extends StatefulWidget {
  const StudentExamsScreen({super.key});

  @override
  State<StudentExamsScreen> createState() => _StudentExamsScreenState();
}

class _StudentExamsScreenState extends State<StudentExamsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _exams = [];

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
      final res = await ApiV1.get('student/online-exams');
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

  static (String, Color, Color) stateLabel(String? s) {
    switch (s) {
      case 'open':
        return ('متاح الآن', SelaColors.okFg, SelaColors.okBg);
      case 'in_progress':
        return ('بدأته', SelaColors.warnFg, SelaColors.warnBg);
      case 'upcoming':
        return ('قادم', SelaColors.text2, SelaColors.segment);
      case 'submitted':
        return ('تم التسليم', SelaColors.primary, SelaColors.tint);
      case 'missed':
        return ('فاتك', SelaColors.badFg, SelaColors.badBg);
      default:
        return ('انتهى', SelaColors.text2, SelaColors.segment);
    }
  }

  Future<void> _open(Map<String, dynamic> e) async {
    final id = e['id'];
    final state = e['state']?.toString();
    if (state == 'submitted' || state == 'expired') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => ExamResultScreen(examId: id)));
    } else if (state == 'open' || state == 'in_progress') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => ExamIntroScreen(exam: e)));
    } else {
      return;
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final active = _exams.where((e) => e['state'] == 'open' || e['state'] == 'in_progress').toList();
    final rest = _exams.where((e) => !(e['state'] == 'open' || e['state'] == 'in_progress')).toList();
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('الامتحانات'),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: _exams.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 120),
                      SelaStatus(emptyText: 'لا توجد امتحانات حالياً', emptyIcon: Icons.assignment_outlined),
                    ])
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        for (final e in active) ...[_activeCard(e), const SizedBox(height: 12)],
                        if (rest.isNotEmpty)
                          SelaCard(
                            padding: EdgeInsets.zero,
                            child: Column(children: [
                              for (var i = 0; i < rest.length; i++) _row(rest[i], i),
                            ]),
                          ),
                      ],
                    ),
            ),
    );
  }

  Widget _activeCard(Map<String, dynamic> e) {
    final inProgress = e['state'] == 'in_progress';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: SelaColors.primary, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_subject(e), style: selaText(13, color: const Color(0xffBFD6D9))),
          Text(e['title']?.toString() ?? '', style: selaText(19, weight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          Text('${e['question_count'] ?? 0} أسئلة · ${e['duration_label'] ?? ''}', style: selaText(13, color: const Color(0xffBFD6D9))),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _open(e),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: SelaColors.gold,
                foregroundColor: const Color(0xff062A33),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(inProgress ? 'متابعة الامتحان' : 'ابدأ الامتحان',
                  style: selaText(15, weight: FontWeight.w700, color: const Color(0xff062A33))),
            ),
          ),
        ],
      ),
    );
  }

  String _subject(Map<String, dynamic> e) => e['subject'] is Map ? e['subject']['name']?.toString() ?? '' : '';

  Widget _row(Map<String, dynamic> e, int i) {
    final (label, fg, bg) = stateLabel(e['state']?.toString());
    final a = e['attempt'];
    final score = a is Map && a['result_visible'] == true && a['percent'] != null ? '${money(toNum(a['percent']))}%' : null;
    final sub = e['state'] == 'upcoming' ? 'يبدأ ${e['available_from'] ?? ''}' : _subject(e);
    return InkWell(
      onTap: (e['state'] == 'submitted' || e['state'] == 'expired') ? () => _open(e) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
        child: Row(
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e['title']?.toString() ?? '', style: selaText(15, weight: FontWeight.w700)),
                if (sub.isNotEmpty) Text(sub, style: selaText(13, color: SelaColors.muted)),
              ]),
            ),
            if (score != null)
              Text(score, style: selaText(15, weight: FontWeight.w700, color: SelaColors.primary))
            else
              SelaPill(label, fg: fg, bg: bg),
          ],
        ),
      ),
    );
  }
}

/// Intro before starting: instructions, counts and the start button.
class ExamIntroScreen extends StatefulWidget {
  final Map<String, dynamic> exam;
  const ExamIntroScreen({super.key, required this.exam});

  @override
  State<ExamIntroScreen> createState() => _ExamIntroScreenState();
}

class _ExamIntroScreenState extends State<ExamIntroScreen> {
  bool _starting = false;

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final take = await ApiV1.post('student/online-exams/${widget.exam['id']}/start');
      if (!mounted) return;
      await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ExamTakeScreen(examId: widget.exam['id'], take: take)));
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _starting = false);
      selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exam;
    final inProgress = e['state'] == 'in_progress';
    final facts = <(String, String)>[
      ('عدد الأسئلة', '${e['question_count'] ?? 0}'),
      ('المدة', e['duration_label']?.toString() ?? ''),
      ('درجة النجاح', '${e['pass_percent'] ?? 50}%'),
      ('ينتهي', e['available_to']?.toString() ?? ''),
    ];
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar(e['title']?.toString() ?? 'امتحان', subtitle: e['subject'] is Map ? e['subject']['name']?.toString() : null),
      bottomNavigationBar: SelaBottomBar(
        label: inProgress ? 'متابعة الامتحان' : 'ابدأ الآن',
        caption: inProgress ? 'الوقت يستمر في الحساب' : 'لديك محاولة واحدة، ويبدأ الوقت عند الضغط',
        busy: _starting,
        onPressed: _start,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          SelaCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < facts.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
                  child: Row(children: [
                    Expanded(child: Text(facts[i].$1, style: selaText(14, color: SelaColors.muted))),
                    Text(facts[i].$2, textDirection: TextDirection.rtl, style: selaText(14, weight: FontWeight.w700)),
                  ]),
                ),
            ]),
          ),
          if ((e['instructions']?.toString() ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            SelaCard(child: Text(e['instructions'].toString(), style: selaText(14, color: SelaColors.text2, height: 1.8))),
          ],
        ],
      ),
    );
  }
}

/// Taking the exam: one question at a time, a countdown, autosave and submit.
class ExamTakeScreen extends StatefulWidget {
  final dynamic examId;
  final Map<String, dynamic> take;
  const ExamTakeScreen({super.key, required this.examId, required this.take});

  @override
  State<ExamTakeScreen> createState() => _ExamTakeScreenState();
}

class _ExamTakeScreenState extends State<ExamTakeScreen> {
  late final List<Map<String, dynamic>> _questions = listOf(widget.take['questions']);
  final Map<String, int> _answers = {};
  int _index = 0;
  late int _remaining = (toNum(widget.take['remaining_seconds'])).round();
  late DateTime _deadline = DateTime.now().add(Duration(seconds: _remaining));
  Timer? _tick;
  Timer? _autosave;
  bool _dirty = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final saved = widget.take['answers'];
    if (saved is Map) {
      saved.forEach((k, v) {
        final o = int.tryParse(v.toString());
        if (o != null) _answers[k.toString()] = o;
      });
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _deadline.difference(DateTime.now()).inSeconds;
      if (!mounted) return;
      setState(() => _remaining = left < 0 ? 0 : left);
      if (left <= 0) _submit(timeUp: true);
    });
    _autosave = Timer.periodic(const Duration(seconds: 25), (_) => _save());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _autosave?.cancel();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_dirty || _submitting) return;
    _dirty = false;
    try {
      final res = await ApiV1.put('student/online-exams/${widget.examId}/answers', {'answers': _answers});
      final left = int.tryParse(res['remaining_seconds']?.toString() ?? '');
      if (left != null) _deadline = DateTime.now().add(Duration(seconds: left));
    } on ApiError catch (e) {
      if (e.code == 'time_up') {
        _finish();
      } else {
        _dirty = true;
      }
    }
  }

  void _pick(int optionId) {
    setState(() => _answers[_questions[_index]['id'].toString()] = optionId);
    _dirty = true;
    _save();
  }

  Future<void> _confirmSubmit() async {
    final blank = _questions.length - _answers.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تسليم الامتحان؟', style: selaText(17, weight: FontWeight.w700)),
        content: Text(blank > 0 ? 'لم تجب على $blank من الأسئلة. لا يمكنك التعديل بعد التسليم.' : 'لا يمكنك التعديل بعد التسليم.',
            style: selaText(14, color: SelaColors.muted, height: 1.7)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('رجوع', style: selaText(14, color: SelaColors.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('تسليم', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary))),
        ],
      ),
    );
    if (ok == true) _submit();
  }

  Future<void> _submit({bool timeUp = false}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    _tick?.cancel();
    _autosave?.cancel();
    try {
      await ApiV1.post('student/online-exams/${widget.examId}/submit', {'answers': _answers});
    } on ApiError catch (e) {
      // time_up / already_submitted: the server already graded the saved answers.
      if (e.code != 'time_up' && e.code != 'already_submitted' && !timeUp) {
        if (!mounted) return;
        setState(() => _submitting = false);
        selaToast(context, e.message, error: true);
        return;
      }
    }
    _finish();
  }

  void _finish() {
    if (!mounted) return;
    _tick?.cancel();
    _autosave?.cancel();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ExamResultScreen(examId: widget.examId)));
  }

  String get _clock {
    final m = _remaining ~/ 60, s = _remaining % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Scaffold(backgroundColor: SelaColors.bg, appBar: selaAppBar('الامتحان'), body: const SelaStatus(emptyText: 'لا توجد أسئلة'));
    }
    final q = _questions[_index];
    final chosen = _answers[q['id'].toString()];
    final last = _index == _questions.length - 1;
    final exam = widget.take['exam'];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _save();
        if (context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: SelaColors.bg,
        appBar: selaAppBar(exam is Map ? exam['title']?.toString() ?? 'الامتحان' : 'الامتحان', actions: [
          Container(
            margin: const EdgeInsetsDirectional.only(end: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _remaining < 60 ? SelaColors.badBg : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _remaining < 60 ? SelaColors.badBg : SelaColors.border),
            ),
            child: Text(_clock,
                textDirection: TextDirection.ltr,
                style: selaText(15, weight: FontWeight.w700, color: _remaining < 60 ? SelaColors.badFg : SelaColors.primary)),
          ),
        ]),
        bottomNavigationBar: SelaBottomBar(
          label: last ? 'تسليم الامتحان' : 'السؤال التالي',
          busy: _submitting,
          onPressed: last ? _confirmSubmit : () => setState(() => _index++),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _steps(),
            const SizedBox(height: 18),
            Text('السؤال ${_index + 1} من ${_questions.length}', style: selaText(13, color: SelaColors.muted)),
            const SizedBox(height: 6),
            Text(q['body']?.toString() ?? '', style: selaText(19, weight: FontWeight.w700, height: 1.6)),
            const SizedBox(height: 16),
            for (final o in listOf(q['options'])) ...[
              _option(o, chosen),
              const SizedBox(height: 10),
            ],
            if (_index > 0)
              TextButton(
                onPressed: () => setState(() => _index--),
                child: Text('السؤال السابق', style: selaText(14, weight: FontWeight.w700, color: SelaColors.muted)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _steps() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < _questions.length; i++)
          GestureDetector(
            onTap: () => setState(() => _index = i),
            child: Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == _index
                    ? SelaColors.primary
                    : _answers.containsKey(_questions[i]['id'].toString())
                        ? SelaColors.tint
                        : Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: i == _index ? null : Border.all(color: SelaColors.border),
              ),
              child: Text('${i + 1}',
                  style: selaText(12, weight: FontWeight.w700, color: i == _index ? Colors.white : SelaColors.text2)),
            ),
          ),
      ],
    );
  }

  Widget _option(Map<String, dynamic> o, int? chosen) {
    final id = int.tryParse(o['id'].toString()) ?? -1;
    final on = chosen == id;
    return Semantics(
      selected: on,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _submitting ? null : () => _pick(id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: on ? SelaColors.tint : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? SelaColors.primary : SelaColors.border, width: on ? 2 : 1),
          ),
          child: Row(children: [
            Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: on ? SelaColors.primary : SelaColors.disabled, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(o['body']?.toString() ?? '', style: selaText(15, weight: on ? FontWeight.w700 : FontWeight.w500))),
          ]),
        ),
      ),
    );
  }
}

/// Result after submitting (or when the result becomes visible).
class ExamResultScreen extends StatefulWidget {
  final dynamic examId;
  const ExamResultScreen({super.key, required this.examId});

  @override
  State<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends State<ExamResultScreen> {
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
      final res = await ApiV1.get('student/online-exams/${widget.examId}/result');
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

  @override
  Widget build(BuildContext context) {
    final exam = _data['exam'];
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('النتيجة', subtitle: exam is Map ? exam['title']?.toString() : null),
      body: _loading || _error != null ? SelaStatus(loading: _loading, error: _error, onRetry: _load) : _body(),
    );
  }

  Widget _body() {
    final r = _data['result'];
    if (_data['result_visible'] != true || r is! Map) {
      return const SelaStatus(
        emptyText: 'تم تسليم إجاباتك.\nستظهر النتيجة بعد انتهاء موعد الامتحان.',
        emptyIcon: Icons.task_alt_rounded,
      );
    }
    final passed = r['passed'] == true;
    final counts = r['counts'] is Map ? r['counts'] as Map : const {};
    final questions = _data['answers_visible'] == true ? listOf(_data['questions']) : const <Map<String, dynamic>>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        SelaCard(
          radius: 22,
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            Text('${money(toNum(r['percent']))}%', style: selaText(44, weight: FontWeight.w700, color: SelaColors.primary)),
            Text('${money(toNum(r['score']))} من ${money(toNum(r['total']))}', style: selaText(14, color: SelaColors.muted)),
            const SizedBox(height: 10),
            passed
                ? const SelaPill('ناجح', fg: SelaColors.okFg, bg: SelaColors.okBg)
                : const SelaPill('لم تنجح', fg: SelaColors.badFg, bg: SelaColors.badBg),
          ]),
        ),
        const SizedBox(height: 14),
        Row(children: [
          _count('صحيحة', counts['correct'], SelaColors.okFg),
          const SizedBox(width: 10),
          _count('خاطئة', counts['wrong'], SelaColors.badFg),
          const SizedBox(width: 10),
          _count('بدون إجابة', counts['blank'], SelaColors.muted),
        ]),
        for (final q in questions) ...[const SizedBox(height: 12), _review(q)],
      ],
    );
  }

  Widget _count(String label, dynamic v, Color c) => Expanded(
        child: SelaCard(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(children: [
            Text('${v ?? 0}', style: selaText(20, weight: FontWeight.w700, color: c)),
            Text(label, style: selaText(12, color: SelaColors.muted)),
          ]),
        ),
      );

  Widget _review(Map<String, dynamic> q) {
    final chosen = q['chosen_option_id']?.toString();
    final correct = q['correct_option_id']?.toString();
    return SelaCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${q['number'] ?? ''}. ${q['body'] ?? ''}', style: selaText(15, weight: FontWeight.w700, height: 1.6)),
        const SizedBox(height: 8),
        for (final o in listOf(q['options']))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              Icon(
                o['id'].toString() == correct
                    ? Icons.check_circle_rounded
                    : o['id'].toString() == chosen
                        ? Icons.cancel_rounded
                        : Icons.circle_outlined,
                size: 18,
                color: o['id'].toString() == correct
                    ? SelaColors.okFg
                    : o['id'].toString() == chosen
                        ? SelaColors.badFg
                        : SelaColors.disabled,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(o['body']?.toString() ?? '', style: selaText(14, color: SelaColors.text2))),
            ]),
          ),
        if ((q['explanation']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(q['explanation'].toString(), style: selaText(13, color: SelaColors.muted, height: 1.6)),
        ],
      ]),
    );
  }
}
