import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// "نتائجي": the student's marks per exam (GET student/marks), one exam at a time.
class StudentResultsScreen extends StatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  State<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends State<StudentResultsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _exams = [];
  int _selected = 0;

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
      final res = await ApiV1.get('student/marks');
      final exams = listOf(res['exams']);
      if (!mounted) return;
      setState(() {
        _exams = exams;
        // Open on the latest exam that already has marks.
        final marked = exams.lastIndexWhere((e) => e['percent'] != null);
        _selected = marked >= 0 ? marked : (exams.isEmpty ? 0 : exams.length - 1);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiError ? e.message : 'تعذر تحميل النتائج';
      });
    }
  }

  static String _grade(double pct) {
    if (pct >= 85) return 'ممتاز';
    if (pct >= 75) return 'جيد جداً';
    if (pct >= 65) return 'جيد';
    if (pct >= 50) return 'مقبول';
    return 'راسب';
  }

  static String _n(dynamic v) {
    final d = toNum(v);
    return d == d.roundToDouble() ? d.toInt().toString() : d.toStringAsFixed(1);
  }

  Widget _examPicker() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _exams.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => SelaChip(
          nameOf(_exams[i]).isEmpty ? 'امتحان ${i + 1}' : nameOf(_exams[i]),
          selected: i == _selected,
          onTap: () => setState(() => _selected = i),
        ),
      ),
    );
  }

  Widget _summary(Map<String, dynamic> exam) {
    final pct = toNum(exam['percent']);
    final hasPct = exam['percent'] != null;
    return SelaCard(
      radius: 22,
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: hasPct ? (pct / 100).clamp(0, 1).toDouble() : 0,
                    strokeWidth: 9,
                    backgroundColor: SelaColors.divider,
                    color: SelaColors.primary,
                  ),
                ),
                Text(hasPct ? '${_n(pct)}%' : '--', style: selaText(17, weight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('المعدل العام', style: selaText(13, color: SelaColors.muted)),
                Text(hasPct ? _grade(pct) : 'لم تُرصد بعد',
                    style: selaText(22, weight: FontWeight.w700, color: SelaColors.primary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _subjects(Map<String, dynamic> exam) {
    final subs = listOf(exam['subjects']);
    if (subs.isEmpty) return const SizedBox.shrink();
    return SelaGroup(children: [
      for (var i = 0; i < subs.length; i++) _subjectRow(subs[i], i == 0),
    ]);
  }

  Widget _subjectRow(Map<String, dynamic> s, bool first) {
    final has = s['has_mark'] == true;
    final pct = toNum(s['percent']);
    final failed = has && s['passed'] == false;
    final bar = failed ? SelaColors.badFg : (pct >= 90 ? SelaColors.gold : SelaColors.primary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: SelaColors.divider))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(nameOf(s), style: selaText(15, weight: FontWeight.w700))),
              if (has)
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: _n(s['obtained']),
                      style: selaText(15, weight: FontWeight.w700, color: failed ? SelaColors.badFg : SelaColors.ink)),
                  TextSpan(text: ' / ${_n(s['max'])}', style: selaText(12, color: SelaColors.muted)),
                ]))
              else
                Text('—', style: selaText(14, color: SelaColors.muted)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: has ? (pct / 100).clamp(0, 1).toDouble() : 0,
              minHeight: 6,
              backgroundColor: SelaColors.divider,
              color: bar,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exam = _exams.isEmpty ? null : _exams[_selected];
    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: SelaColors.primary,
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              const SelaPageHeader('نتائجي'),
              const SizedBox(height: 14),
              if (_loading || _error != null || exam == null)
                SizedBox(
                  height: 360,
                  child: SelaStatus(
                    loading: _loading,
                    error: _error,
                    onRetry: _load,
                    emptyText: 'لا توجد درجات منشورة بعد.',
                    emptyIcon: Icons.bar_chart_rounded,
                  ),
                )
              else ...[
                if (_exams.length > 1) ...[_examPicker(), const SizedBox(height: 14)],
                _summary(exam),
                const SizedBox(height: 14),
                _subjects(exam),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
