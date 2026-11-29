import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/sela_ui.dart';
import 'account_screen.dart';
import 'finance_screen.dart';
import 'home_tabs.dart';
import 'manage_admins_screen.dart';
import 'manage_schools_screen.dart';
import 'student_exams_screen.dart';
import 'student_results_screen.dart';
import 'students_qr_scanner_screen.dart';
import 'students_screen.dart';

/// The signed-in app: a bottom tab bar whose tabs depend on the role.
///
/// - School admin: home, students, QR scan (raised centre button), finance, account.
/// - Student: home, exams, results, account.
/// - Super admin: home, schools, school admins, account.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _Tab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget? page;
  final bool center;
  const _Tab(this.label, this.icon, this.activeIcon, this.page, {this.center = false});
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _role;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _role = p.getString('role') ?? 'admin');
    });
  }

  void _goTo(int i) => setState(() => _index = i);

  List<_Tab> _tabs() {
    switch (_role) {
      case 'student':
        return const [
          _Tab('الرئيسية', Icons.home_outlined, Icons.home_rounded, StudentHomeTab()),
          _Tab('الامتحانات', Icons.fact_check_outlined, Icons.fact_check_rounded, StudentExamsScreen()),
          _Tab('النتائج', Icons.bar_chart_outlined, Icons.bar_chart_rounded, StudentResultsScreen()),
          _Tab('حسابي', Icons.person_outline_rounded, Icons.person_rounded, AccountScreen()),
        ];
      case 'super_admin':
        return const [
          _Tab('الرئيسية', Icons.home_outlined, Icons.home_rounded, SuperHomeTab()),
          _Tab('المدارس', Icons.apartment_outlined, Icons.apartment_rounded, ManageSchoolsScreen()),
          _Tab('المدراء', Icons.shield_outlined, Icons.shield_rounded, ManageAdminsScreen()),
          _Tab('حسابي', Icons.person_outline_rounded, Icons.person_rounded, AccountScreen()),
        ];
      default:
        return [
          _Tab('الرئيسية', Icons.home_outlined, Icons.home_rounded, AdminHomeTab(onOpenTab: _goTo)),
          const _Tab('الطلاب', Icons.people_outline_rounded, Icons.people_rounded, StudentsScreen(embedded: true)),
          const _Tab('مسح QR', Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded, null, center: true),
          const _Tab('المالية', Icons.account_balance_wallet_outlined, Icons.account_balance_wallet_rounded,
              FinanceScreen(embedded: true)),
          const _Tab('حسابي', Icons.person_outline_rounded, Icons.person_rounded, AccountScreen()),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_role == null) {
      return const Scaffold(body: SelaStatus(loading: true));
    }
    final tabs = _tabs();
    if (_index >= tabs.length) _index = 0;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: IndexedStack(
        index: _index,
        children: [for (final t in tabs) t.page ?? const SizedBox.shrink()],
      ),
      bottomNavigationBar: _BottomBar(
        tabs: tabs,
        index: _index,
        onTap: (i) {
          if (tabs[i].center) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentsQrScannerScreen()));
          } else {
            _goTo(i);
          }
        },
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final List<_Tab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.tabs, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: SelaColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: tabs[i].center
                      ? Center(
                          child: Semantics(
                            button: true,
                            label: tabs[i].label,
                            child: Transform.translate(
                              offset: const Offset(0, -14),
                              child: Material(
                                color: SelaColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(color: SelaColors.bg, width: 4),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => onTap(i),
                                  child: SizedBox(
                                    width: 58,
                                    height: 58,
                                    child: Icon(tabs[i].icon, color: Colors.white, size: 26),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : InkWell(
                          onTap: () => onTap(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(i == index ? tabs[i].activeIcon : tabs[i].icon,
                                  size: 24, color: i == index ? SelaColors.primary : const Color(0xff657679)),
                              const SizedBox(height: 2),
                              Text(
                                tabs[i].label,
                                style: selaText(11,
                                    weight: i == index ? FontWeight.w700 : FontWeight.w500,
                                    color: i == index ? SelaColors.primary : const Color(0xff657679)),
                              ),
                            ],
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
