import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';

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
    final classesData = await _safeMap('admin/classes');
    final classes = (classesData['classes'] as List? ?? const [])
        .cast<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final studentsFuture = _safeMap('admin/students');
    final semestersFuture = _safeMap('admin/semesters');
    final expensesFuture = _safeMap('admin/expenses');
    final perClass = await Future.wait(
      classes.map((klass) async {
        final classId = (klass['id'] as num?)?.toInt() ?? 0;
        if (classId <= 0) {
          return const _ClassStats(sections: 0, subjects: 0, paid: 0, due: 0);
        }
        final sectionsFuture = _safeMap(
          'admin/sections',
          queryParameters: {'class_id': '$classId'},
        );
        final subjectsFuture = _safeMap(
          'admin/subjects',
          queryParameters: {'class_id': '$classId'},
        );
        final invoicesFuture = _safeMap(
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
            (sum, item) =>
                sum + ((item['paid_total'] as num?)?.toDouble() ?? 0),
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
    final students = (studentsData['students'] as List? ?? const [])
        .cast<Map>();
    return _DashboardStats(
      year: studentsData['year']?.toString() ?? '',
      currency: expensesData['currency']?.toString() ?? 'د.ل',
      classes: classes.length,
      sections: perClass.fold<int>(0, (sum, item) => sum + item.sections),
      subjects: perClass.fold<int>(0, (sum, item) => sum + item.subjects),
      semesters: (semestersData['semesters'] as List? ?? const []).length,
      students: students.length,
      activeStudents: students.where((item) => item['active'] == true).length,
      withdrawnStudents: students
          .where((item) => item['active'] == false)
          .length,
      paid: perClass.fold<double>(0, (sum, item) => sum + item.paid),
      due: perClass.fold<double>(0, (sum, item) => sum + item.due),
      expenses: (expensesData['total'] as num?)?.toDouble() ?? 0,
    );
  }

  Future<Map<String, dynamic>> _safeMap(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _apiClient.getMap(path, queryParameters: queryParameters);
    } on Exception {
      return const {};
    }
  }

  void _reload() {
    setState(() {
      _future = _loadStats();
    });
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
            title: 'مرحباً ${user.name}',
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
              return _StatsSection(
                stats: snapshot.data ?? _DashboardStats.empty(),
              );
            },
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
      _StatItem(
        'المراحل الدراسية',
        '${stats.classes}',
        'الفصول ${stats.sections}',
      ),
      _StatItem('المواد', '${stats.subjects}', 'الفترات ${stats.semesters}'),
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

  factory _DashboardStats.empty() {
    return const _DashboardStats(
      year: '',
      currency: 'د.ل',
      classes: 0,
      sections: 0,
      subjects: 0,
      semesters: 0,
      students: 0,
      activeStudents: 0,
      withdrawnStudents: 0,
      paid: 0,
      due: 0,
      expenses: 0,
    );
  }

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

String _fmt(num value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2);
}
