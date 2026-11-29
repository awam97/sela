import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';
import 'admin_exams_screen.dart';
import 'attendance_screen.dart';
import 'manage_admins_screen.dart';
import 'manage_cities_screen.dart';
import 'manage_schools_screen.dart';
import 'marks_screen.dart';
import 'my_invoices_screen.dart';
import 'news_screen.dart';
import 'students_screen.dart';
import 'timetable_screen.dart';

/// The signed-in person as saved at sign-in.
class SelaMe {
  final int id;
  final String name;
  final String role;
  final String school;
  final String className;
  final String section;
  const SelaMe(this.id, this.name, this.role, this.school, this.className, this.section);

  static Future<SelaMe> load() async {
    final p = await SharedPreferences.getInstance();
    return SelaMe(
      p.getInt('user_id') ?? 0,
      p.getString('name') ?? '',
      p.getString('role') ?? 'admin',
      p.getString('school_name') ?? '',
      p.getString('class_name') ?? '',
      p.getString('section_name') ?? '',
    );
  }

  String get firstName => name.trim().split(RegExp(r'\s+')).first;
}

String _count(dynamic v) => v == null ? '--' : money(toNum(v));

String _greeting() => DateTime.now().hour < 12 ? 'صباح الخير' : 'مساء الخير';

Widget _tabBody({required Future<void> Function() onRefresh, required List<Widget> children}) {
  return SafeArea(
    bottom: false,
    child: RefreshIndicator(
      color: SelaColors.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: children,
      ),
    ),
  );
}

void _push(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

// ------------------------------------------------------------------ school admin

class AdminHomeTab extends StatefulWidget {
  /// Switches the bottom bar to another tab (1 = students).
  final ValueChanged<int>? onOpenTab;
  const AdminHomeTab({super.key, this.onOpenTab});

  @override
  State<AdminHomeTab> createState() => _AdminHomeTabState();
}

class _AdminHomeTabState extends State<AdminHomeTab> {
  SelaMe? _me;
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = await SelaMe.load();
    if (mounted) setState(() => _me = me);
    final res = await ApiService.getDashboard();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['status'] == 'success') {
        _stats = Map<String, dynamic>.from(res['data'] as Map);
        _error = null;
      } else {
        _error = res['message']?.toString();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    final actions = <(String, IconData, VoidCallback)>[
      ('الحضور', Icons.fact_check_outlined, () => _push(context, const AttendanceScreen())),
      ('الدرجات', Icons.edit_outlined, () => _push(context, const MarksScreen())),
      ('طالب جديد', Icons.person_add_alt_outlined, () => _push(context, const StudentsScreen(openAddForm: true))),
      ('الامتحانات', Icons.assignment_turned_in_outlined, () => _push(context, const AdminExamsScreen())),
    ];
    return _tabBody(onRefresh: _load, children: [
      Row(
        children: [
          SelaAvatar(me?.name ?? '',
              size: 44,
              solid: true,
              photoUrl: me == null ? null : ApiV1.personPhoto('admin', me.id),
              headers: ApiV1.imageHeaders),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_greeting(), style: selaText(13, color: SelaColors.muted)),
                Text(me?.name ?? '', style: selaText(17, weight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      // Summary: total students and today's attendance.
      InkWell(
        onTap: () => widget.onOpenTab?.call(1),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: SelaColors.primary, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('إجمالي الطلاب', style: selaText(13, color: const Color(0xffBFD6D9))),
              _loading
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
                    )
                  : Text(_count(_stats['total_students']),
                      style: selaText(38, weight: FontWeight.w700, color: Colors.white, height: 1.25)),
              Text('حضور اليوم \u2066${_stats['attendance_today_percent'] ?? '--'}\u2069',
                  style: selaText(13, color: const Color(0xffBFD6D9))),
            ],
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: selaText(13, color: SelaColors.badFg)),
      ],
      const SizedBox(height: 16),
      SelaCard(
        padding: EdgeInsets.zero,
        radius: 18,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _push(context, const NewsScreen(isAdmin: true)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: SelaColors.warnBg, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.campaign_outlined, size: 21, color: SelaColors.warnFg),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('أخبار المدرسة', style: selaText(15, weight: FontWeight.w700))),
                const Icon(Icons.chevron_right_rounded, color: SelaColors.muted),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text('إجراءات سريعة', style: selaText(16, weight: FontWeight.w700)),
      const SizedBox(height: 12),
      Row(
        children: [
          for (final a in actions)
            Expanded(
              child: InkWell(
                onTap: a.$3,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: SelaColors.border),
                        ),
                        child: Icon(a.$2, color: SelaColors.primary, size: 24),
                      ),
                      const SizedBox(height: 6),
                      Text(a.$1,
                          textAlign: TextAlign.center,
                          style: selaText(12, weight: FontWeight.w600, color: SelaColors.text2)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ]);
  }
}

// ------------------------------------------------------------------ student

class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  SelaMe? _me;
  List<Map<String, dynamic>> _homework = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = await SelaMe.load();
    if (mounted) setState(() => _me = me);
    try {
      final res = await ApiV1.get('student/homework');
      if (mounted) setState(() => _homework = listOf(res['homework']).take(3).toList());
    } catch (_) {
      // Homework is optional on the home screen; leave the section out.
    }
  }

  String _due(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    final today = DateTime.now();
    final days = DateTime(d.year, d.month, d.day).difference(DateTime(today.year, today.month, today.day)).inDays;
    if (days == 0) return 'اليوم';
    if (days == 1) return 'غداً';
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    final place = [me?.className ?? '', me?.section ?? ''].where((s) => s.isNotEmpty).join(' · ');
    final tiles = <(String, IconData, Widget)>[
      ('الجدول', Icons.calendar_month_outlined, TimetableScreen(className: place.isEmpty ? null : place)),
      ('الأخبار', Icons.notifications_none_rounded, const NewsScreen()),
      ('الفواتير', Icons.receipt_long_outlined, const MyInvoicesScreen()),
    ];
    return _tabBody(onRefresh: _load, children: [
      if (me != null && me.school.isNotEmpty) Text(me.school, style: selaText(13, color: SelaColors.muted)),
      Text('أهلاً، ${me?.firstName ?? ''}', style: selaText(22, weight: FontWeight.w700)),
      const SizedBox(height: 16),
      // Digital student ID with the attendance QR code.
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: SelaColors.primary, borderRadius: BorderRadius.circular(26)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo_white.png', width: 64, fit: BoxFit.contain),
                const SizedBox(width: 10),
                Text('بطاقة الطالب الرقمية',
                    style: selaText(13, weight: FontWeight.w700, color: const Color(0xffBFD6D9))),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: me == null
                      ? const SizedBox(width: 120, height: 120)
                      : Image.network(
                          'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${me.id}',
                          width: 120,
                          height: 120,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            width: 120,
                            height: 120,
                            child: Icon(Icons.qr_code_2_rounded, size: 64, color: SelaColors.disabled),
                          ),
                        ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(me?.name ?? '', style: selaText(18, weight: FontWeight.w700, color: Colors.white)),
                      if (place.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(place, style: selaText(13, color: const Color(0xffBFD6D9))),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18), side: const BorderSide(color: SelaColors.border)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _push(context, tiles[i].$3),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(tiles[i].$2, size: 22, color: SelaColors.primary),
                        const SizedBox(height: 6),
                        Text(tiles[i].$1, style: selaText(14, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      if (_homework.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('الواجبات القادمة', style: selaText(16, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        SelaGroup(children: [
          for (var i = 0; i < _homework.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                  border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle, color: i == 0 ? SelaColors.gold : SelaColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_homework[i]['title']?.toString() ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: selaText(15, weight: FontWeight.w700)),
                  ),
                  Text(_due(_homework[i]['due']?.toString() ?? ''),
                      style: selaText(12, weight: FontWeight.w700, color: SelaColors.text2)),
                ],
              ),
            ),
        ]),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ super admin

class SuperHomeTab extends StatefulWidget {
  const SuperHomeTab({super.key});

  @override
  State<SuperHomeTab> createState() => _SuperHomeTabState();
}

class _SuperHomeTabState extends State<SuperHomeTab> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.getDashboard();
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res['status'] == 'success') {
        _stats = Map<String, dynamic>.from(res['data'] as Map);
        _error = null;
      } else {
        _error = res['message']?.toString();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    String v(String k) => _loading ? '…' : _count(_stats[k]);
    final stats = <(String, String, IconData)>[
      (v('total_schools'), 'مدرسة', Icons.apartment_outlined),
      (v('total_students'), 'طالباً على المنصة', Icons.people_outline_rounded),
    ];
    return _tabBody(onRefresh: _load, children: [
      Row(
        children: [
          Image.asset('assets/images/logo.png', width: 72, fit: BoxFit.contain),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الإدارة العامة', style: selaText(13, color: SelaColors.muted)),
                Text('منصة صلة', style: selaText(18, weight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: SelaCard(
                radius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(stats[i].$3, size: 20, color: SelaColors.primary),
                    const SizedBox(height: 6),
                    Text(stats[i].$1, style: selaText(22, weight: FontWeight.w700, height: 1.3)),
                    Text(stats[i].$2, style: selaText(12, color: SelaColors.muted)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
      if (_error != null) ...[
        const SizedBox(height: 12),
        Text(_error!, style: selaText(13, color: SelaColors.badFg)),
      ],
      const SizedBox(height: 20),
      const SelaGroupTitle('إدارة المنصة'),
      SelaGroup(children: [
        SelaListRow(
          first: true,
          icon: Icons.location_on_outlined,
          label: 'المدن والمناطق',
          value: _loading ? '' : '${_stats['total_cities'] ?? ''}',
          onTap: () => _push(context, const ManageCitiesScreen()),
        ),
        SelaListRow(
          icon: Icons.apartment_outlined,
          label: 'المدارس',
          value: _loading ? '' : '${_stats['total_schools'] ?? ''}',
          onTap: () => _push(context, const ManageSchoolsScreen()),
        ),
        SelaListRow(
          icon: Icons.shield_outlined,
          label: 'مسؤولو المدارس',
          value: _loading ? '' : '${_stats['total_admins'] ?? ''}',
          onTap: () => _push(context, const ManageAdminsScreen()),
        ),
      ]),
    ]);
  }
}
