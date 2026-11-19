import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// Student: weekly timetable, one school day at a time.
/// API: `GET student/timetable` -> `{periods: [{day, day_index (1 = Sat .. 7 = Fri), subject, start, end}]}`.
class TimetableScreen extends StatefulWidget {
  final String? className;
  const TimetableScreen({super.key, this.className});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  static const _names = {1: 'السبت', 2: 'الأحد', 3: 'الاثنين', 4: 'الثلاثاء', 5: 'الأربعاء', 6: 'الخميس', 7: 'الجمعة'};

  bool _loading = true;
  String? _error;
  Map<int, List<Map<String, dynamic>>> _days = {};
  late int _day = _todayIndex();

  /// Same numbering as the API: 1 = Saturday ... 7 = Friday. (Dart: Monday = 1 ... Sunday = 7.)
  static int _todayIndex() => (DateTime.now().weekday + 1) % 7 + 1;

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
      final res = await ApiV1.get('student/timetable');
      final days = <int, List<Map<String, dynamic>>>{};
      for (final p in listOf(res['periods'])) {
        final i = int.tryParse(p['day_index']?.toString() ?? '') ?? 0;
        if (i < 1 || i > 7) continue;
        days.putIfAbsent(i, () => []).add(p);
      }
      for (final list in days.values) {
        list.sort((a, b) => (a['start'] ?? '').toString().compareTo((b['start'] ?? '').toString()));
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _days = days;
        if (!_tabs.contains(_day)) _day = _tabs.first;
      });
    } on ApiError catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  /// Days that have lessons; Sunday to Thursday when the timetable is empty.
  List<int> get _tabs {
    final keys = _days.keys.toList()..sort();
    return keys.isEmpty ? [2, 3, 4, 5, 6] : keys;
  }

  int? _min(dynamic t) {
    final parts = (t?.toString() ?? '').split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
    return (h == null || m == null) ? null : h * 60 + m;
  }

  int _nowSlot(List<Map<String, dynamic>> periods) {
    if (_day != _todayIndex()) return -1;
    final now = DateTime.now();
    final mins = now.hour * 60 + now.minute;
    for (var i = 0; i < periods.length; i++) {
      final start = _min(periods[i]['start']);
      final end = _min(periods[i]['end']) ?? (start == null ? null : start + 45);
      if (start != null && end != null && mins >= start && mins < end) return i;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('الجدول الدراسي', subtitle: widget.className),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [_dayTabs(), const SizedBox(height: 16), _periods()],
              ),
            ),
    );
  }

  Widget _dayTabs() {
    final tabs = _tabs;
    return Row(
      children: [
        for (var k = 0; k < tabs.length; k++) ...[
          if (k > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              selected: _day == tabs[k],
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _day = tabs[k]),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _day == tabs[k] ? SelaColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: _day == tabs[k] ? null : Border.all(color: SelaColors.border),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _names[tabs[k]] ?? '',
                      style: selaText(13,
                          weight: _day == tabs[k] ? FontWeight.w700 : FontWeight.w600,
                          color: _day == tabs[k] ? Colors.white : SelaColors.text2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _periods() {
    final periods = _days[_day] ?? const <Map<String, dynamic>>[];
    if (periods.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: SelaStatus(emptyText: 'لا توجد حصص في هذا اليوم', emptyIcon: Icons.event_busy_rounded),
      );
    }
    final now = _nowSlot(periods);
    return SelaCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            for (var i = 0; i < periods.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: i == now ? const Color(0xffF5F8F7) : Colors.white,
                  border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 46,
                      child: Text(
                        periods[i]['start']?.toString() ?? '',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: selaText(14, weight: FontWeight.w700, color: i == now ? SelaColors.primary : SelaColors.muted),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(periods[i]['subject']?.toString() ?? '', style: selaText(15, weight: FontWeight.w700)),
                          if ((periods[i]['teacher']?.toString() ?? '').isNotEmpty)
                            Text(periods[i]['teacher'].toString(), style: selaText(13, color: SelaColors.muted))
                          else if ((periods[i]['end']?.toString() ?? '').isNotEmpty)
                            Text('حتى ${periods[i]['end']}', style: selaText(13, color: SelaColors.muted)),
                        ],
                      ),
                    ),
                    if (i == now)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(color: SelaColors.gold, borderRadius: BorderRadius.circular(999)),
                        child: Text('الآن', style: selaText(12, weight: FontWeight.w700, color: const Color(0xff062A33))),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
