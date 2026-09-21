import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import 'admin_academics_screen.dart';
import 'admin_attendance_screen.dart';
import 'admin_exams_screen.dart';
import 'admin_expenses_screen.dart';
import 'admin_invoices_screen.dart';
import 'admin_report_marks_screen.dart';
import 'admin_student_marks_screen.dart';
import 'admin_students_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<_DashboardStats> _future;

  ApiClient get _apiClient => widget.controller.apiClient;

  @override
  void initState() {
    super.initState();
    _future = _loadStats();
  }

  Future<_DashboardStats> _loadStats() async {
    final classesData = await _apiClient.getMap('admin/classes');
    final classes = (classesData['classes'] as List? ?? const [])
        .cast<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final studentsFuture = _apiClient.getMap('admin/students');
    final semestersFuture = _apiClient.getMap('admin/semesters');
    final expensesFuture = _apiClient.getMap('admin/expenses');
    final perClass = await Future.wait(
      classes.map((klass) async {
        final classId = (klass['id'] as num?)?.toInt() ?? 0;
        final sectionsFuture = _apiClient.getMap(
          'admin/sections',
          queryParameters: {'class_id': '$classId'},
        );
        final subjectsFuture = _apiClient.getMap(
          'admin/subjects',
          queryParameters: {'class_id': '$classId'},
        );
        final invoicesFuture = _apiClient.getMap(
          'admin/invoices',
          queryParameters: {'class_id': '$classId'},
        );
        final sections = await sectionsFuture;
        final subjects = await subjectsFuture;
        final invoices = await invoicesFuture;
        final invoiceStudents = (invoices['students'] as List? ?? const [])
            .cast<Map>();
        return _ClassStats(
          sections: (sections['sections'] as List? ?? const []).length,
          subjects: (subjects['subjects'] as List? ?? const []).length,
          paid: invoiceStudents.fold<double>(
            0,
            (sum, item) => sum + ((item['paid_total'] as num?)?.toDouble() ?? 0),
          ),
          due: invoiceStudents.fold<double>(
            0,
            (sum, item) => sum + ((item['due_total'] as num?)?.toDouble() ?? 0),
          ),
        );
      }),
    );
    final studentsData = await studentsFuture;
    final semestersData = await semestersFuture;
    final expensesData = await expensesFuture;
    final students = (studentsData['students'] as List? ?? const []).cast<Map>();
    return _DashboardStats(
      year: studentsData['year']?.toString() ?? '',
      currency: expensesData['currency']?.toString() ?? 'د.ل',
      classes: classes.length,
      sections: perClass.fold<int>(0, (sum, item) => sum + item.sections),
      subjects: perClass.fold<int>(0, (sum, item) => sum + item.subjects),
      semesters: (semestersData['semesters'] as List? ?? const []).length,
      students: students.length,
      activeStudents: students
          .where((item) => item['active'] == true)
          .length,
      withdrawnStudents: students
          .where((item) => item['active'] == false)
          .length,
      paid: perClass.fold<double>(0, (sum, item) => sum + item.paid),
      due: perClass.fold<double>(0, (sum, item) => sum + item.due),
      expenses: (expensesData['total'] as num?)?.toDouble() ?? 0,
    );
  }

  void _reload() {
    setState(() {
      _future = _loadStats();
    });
  }

  void _open(Widget screen) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen)).then((_) => _reload());
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        await _future;
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeroCard(
            title: 'لوحة المدرسة',
            subtitle: user.schoolName.isEmpty
                ? 'إدارة الخدمات اليومية من مكان واحد'
                : user.schoolName,
            action: 'العام ${user.year ?? ''}'.trim(),
          ),
          FutureBuilder<_DashboardStats>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return _ErrorCard(onRetry: _reload);
              }
              return _StatsSection(stats: snapshot.data!);
            },
          ),
          const SizedBox(height: 8),
          Text('الخدمات', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          _ServicesGrid(
            services: [
              _ServiceItem(
                title: 'الطلاب',
                subtitle: 'الملفات والتسجيل',
                icon: Icons.groups_outlined,
                color: const Color(0xFF215663),
                onTap: () => _open(AdminStudentsScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الحضور',
                subtitle: 'اليومي والتقارير',
                icon: Icons.fact_check_outlined,
                color: const Color(0xFF2D7D62),
                onTap: () => _open(AdminAttendanceScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الأكاديمي',
                subtitle: 'فصول ومواد وشُعب',
                icon: Icons.school_outlined,
                color: const Color(0xFF7B5B2E),
                onTap: () => _open(AdminAcademicsScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الامتحانات',
                subtitle: 'الشهرية والدرجات',
                icon: Icons.assignment_turned_in_outlined,
                color: const Color(0xFF8A4F3D),
                onTap: () => _open(AdminExamsScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'استمارة الدرجات',
                subtitle: 'الشهادة والفصول',
                icon: Icons.grading_outlined,
                color: const Color(0xFF496A9A),
                onTap: () =>
                    _open(AdminReportMarksScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'درجات طالب',
                subtitle: 'بحث واستعراض',
                icon: Icons.person_search_outlined,
                color: const Color(0xFF5C6B73),
                onTap: () =>
                    _open(AdminStudentMarksScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الأقساط',
                subtitle: 'المدفوعات والمستحقات',
                icon: Icons.receipt_long_outlined,
                color: const Color(0xFF9A6A20),
                onTap: () => _open(AdminInvoicesScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'المصروفات',
                subtitle: 'الصرف والفئات',
                icon: Icons.business_center_outlined,
                color: const Color(0xFF6C5A8D),
                onTap: () => _open(AdminExpensesScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الرسائل',
                subtitle: 'التواصل المدرسي',
                icon: Icons.mail_outline,
                color: const Color(0xFF1B6B7A),
                onTap: () => _open(MessagesScreen(apiClient: _apiClient)),
              ),
              _ServiceItem(
                title: 'الأحداث',
                subtitle: 'إعلانات ومواعيد',
                icon: Icons.event_outlined,
                color: const Color(0xFF3E6B4F),
                onTap: () => _open(EventsScreen(apiClient: _apiClient)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final String title;
  final String subtitle;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [Color(0xFF174A55), Color(0xFF2B7666)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: Colors.white70)),
          if (action.isNotEmpty) ...[
            const SizedBox(height: 16),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  action,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatsSection extends StatelessWidget {
  const _StatsSection({required this.stats});

  final _DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatItem('الطلاب', '${stats.students}', 'نشط ${stats.activeStudents}'),
      _StatItem('الفصول', '${stats.classes}', 'الشُعب ${stats.sections}'),
      _StatItem('المواد', '${stats.subjects}', 'الفصول ${stats.semesters}'),
      _StatItem(
        'المستحق',
        '${_fmt(stats.due)} ${stats.currency}',
        'مدفوع ${_fmt(stats.paid)}',
      ),
      _StatItem(
        'المصروفات',
        '${_fmt(stats.expenses)} ${stats.currency}',
        stats.year.isEmpty ? 'هذا العام' : stats.year,
      ),
      _StatItem('المنسحبون', '${stats.withdrawnStudents}', 'للمتابعة'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: cards.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) => _StatCard(item: cards[index]),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.item});

  final _StatItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(item.label, style: Theme.of(context).textTheme.labelLarge),
            Text(
              item.value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(item.note, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({required this.services});

  final List<_ServiceItem> services;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: services.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.05,
      ),
      itemBuilder: (context, index) {
        final service = services[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: service.onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: service.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(service.icon, color: service.color),
                  ),
                  const Spacer(),
                  Text(
                    service.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    service.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تعذر تحميل الإحصائيات', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text('يمكنك استخدام الخدمات، أو إعادة المحاولة.'),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
          ],
        ),
      ),
    );
  }
}

class _DashboardStats {
  const _DashboardStats({
    required this.year,
    required this.currency,
    required this.classes,
    required this.sections,
    required this.subjects,
    required this.semesters,
    required this.students,
    required this.activeStudents,
    required this.withdrawnStudents,
    required this.paid,
    required this.due,
    required this.expenses,
  });

  final String year;
  final String currency;
  final int classes;
  final int sections;
  final int subjects;
  final int semesters;
  final int students;
  final int activeStudents;
  final int withdrawnStudents;
  final double paid;
  final double due;
  final double expenses;
}

class _ClassStats {
  const _ClassStats({
    required this.sections,
    required this.subjects,
    required this.paid,
    required this.due,
  });

  final int sections;
  final int subjects;
  final double paid;
  final double due;
}

class _StatItem {
  const _StatItem(this.label, this.value, this.note);

  final String label;
  final String value;
  final String note;
}

class _ServiceItem {
  const _ServiceItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

String _fmt(num value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2);
}
