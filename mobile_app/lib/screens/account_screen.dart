import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';
import 'home_tabs.dart';
import 'login_screen.dart';
import 'manage_cities_screen.dart';
import 'news_screen.dart';
import 'profile_screen.dart';
import 'student_photos_screen.dart';
import 'subjects_screen.dart';

/// "حسابي": who is signed in, a couple of short groups of links, and sign out.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  SelaMe? _me;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final me = await SelaMe.load();
    if (mounted) setState(() => _me = me);
  }

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) => _load());

  String get _roleLabel => switch (_me?.role) {
        'student' => 'طالب',
        'super_admin' => 'المدير العام',
        _ => 'مدير',
      };

  String get _subtitle {
    final me = _me;
    if (me == null) return '';
    if (me.role == 'super_admin') return 'منصة صلة';
    if (me.role == 'student') {
      return [me.className, me.section].where((s) => s.isNotEmpty).join(' · ');
    }
    return me.school.isEmpty ? 'إدارة المدرسة' : 'مدير المدرسة · ${me.school}';
  }

  Future<void> _showMyDetails() async {
    final me = _me;
    if (me == null) return;
    final res = await ApiService.identifyStudent(me.id);
    if (!mounted) return;
    if (res['status'] != 'success') {
      selaToast(context, res['message']?.toString() ?? 'تعذر تحميل البيانات', error: true);
      return;
    }
    final s = Map<String, dynamic>.from(res['data']['student'] as Map);
    final rows = <(String, String)>[
      ('الصف', s['class_name']?.toString() ?? ''),
      ('المدرسة', s['school_name']?.toString() ?? ''),
      ('اسم الأم', s['mother']?.toString() ?? ''),
      ('تاريخ الميلاد', s['birthday']?.toString() ?? ''),
    ].where((r) => r.$2.trim().isNotEmpty).toList();
    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(color: SelaColors.disabled, borderRadius: BorderRadius.circular(3))),
              ),
              const SizedBox(height: 16),
              Text(s['name']?.toString() ?? me.name, style: selaText(18, weight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (var i = 0; i < rows.length; i++)
                Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  decoration: BoxDecoration(
                      border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
                  child: Row(
                    children: [
                      Expanded(child: Text(rows[i].$1, style: selaText(13, color: SelaColors.muted))),
                      Text(rows[i].$2, style: selaText(14, weight: FontWeight.w600)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تسجيل الخروج', style: selaText(18, weight: FontWeight.w700)),
        content: Text('هل تريد تسجيل الخروج من التطبيق؟', style: selaText(14, color: SelaColors.text2)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('إلغاء', style: selaText(14, color: SelaColors.muted)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ApiService.logout();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: Text('خروج', style: selaText(14, weight: FontWeight.w700, color: SelaColors.badFg)),
          ),
        ],
      ),
    );
  }

  List<Widget> _groups() {
    final role = _me?.role ?? 'admin';
    final account = <Widget>[
      if (role == 'student')
        SelaListRow(first: true, icon: Icons.badge_outlined, label: 'بياناتي', onTap: _showMyDetails),
      SelaListRow(
        first: role != 'student',
        icon: Icons.person_outline_rounded,
        label: role == 'student' ? 'الاسم وكلمة المرور' : 'البيانات الشخصية',
        onTap: () => _open(const ProfileScreen()),
      ),
      if (role != 'student')
        SelaListRow(icon: Icons.lock_outline_rounded, label: 'كلمة المرور', onTap: () => _open(const ProfileScreen())),
    ];
    final second = switch (role) {
      'student' => (
          'الدراسة',
          <Widget>[
            SelaListRow(
                first: true,
                icon: Icons.menu_book_outlined,
                label: 'المواد الدراسية',
                onTap: () => _open(const SubjectsScreen())),
          ]
        ),
      'super_admin' => (
          'المنصة',
          <Widget>[
            SelaListRow(
                first: true,
                icon: Icons.location_on_outlined,
                label: 'المدن والمناطق',
                onTap: () => _open(const ManageCitiesScreen())),
          ]
        ),
      _ => (
          'المدرسة',
          <Widget>[
            SelaListRow(
                first: true,
                icon: Icons.campaign_outlined,
                label: 'أخبار المدرسة',
                onTap: () => _open(const NewsScreen(isAdmin: true))),
            SelaListRow(
                icon: Icons.menu_book_outlined, label: 'المواد الدراسية', onTap: () => _open(const SubjectsScreen())),
            SelaListRow(
                icon: Icons.photo_camera_outlined,
                label: 'صور الطلاب',
                onTap: () => _open(const StudentPhotosScreen())),
          ]
        ),
    };
    return [
      const SelaGroupTitle('الحساب'),
      SelaGroup(children: account),
      const SizedBox(height: 16),
      SelaGroupTitle(second.$1),
      SelaGroup(children: second.$2),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const SelaPageHeader('حسابي'),
            const SizedBox(height: 16),
            SelaCard(
              radius: 22,
              child: Row(
                children: [
                  SelaAvatar(me?.name ?? '',
                      size: 60,
                      solid: true,
                      photoUrl: me == null || me.role == 'super_admin'
                          ? null
                          : ApiV1.personPhoto(me.role == 'student' ? 'student' : 'admin', me.id),
                      headers: ApiV1.imageHeaders),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(me?.name ?? '', style: selaText(18, weight: FontWeight.w700)),
                        if (_subtitle.isNotEmpty) Text(_subtitle, style: selaText(13, color: SelaColors.muted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SelaPill(_roleLabel, fg: SelaColors.warnFg, bg: SelaColors.warnBg),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._groups(),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded, size: 19, color: SelaColors.badFg),
                label: Text('تسجيل الخروج', style: selaText(15, weight: FontWeight.w700, color: SelaColors.badFg)),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xffF3D3CF)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
