import 'package:fl_chart/fl_chart.dart';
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
  late Future<_DashboardData?> _future;

  ApiClient get _apiClient => widget.controller.apiClient;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashboardData?> _load() async {
    try {
      final data = await _apiClient.getMap('admin/dashboard');
      return _DashboardData.fromJson(data);
    } on Exception {
      return null;
    }
  }

  void _reload() {
    setState(() {
      _future = _load();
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
      child: FutureBuilder<_DashboardData?>(
        future: _future,
        builder: (context, snapshot) {
          final ready = snapshot.connectionState == ConnectionState.done;
          final data = snapshot.data;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _HeroCard(
                title: 'مرحباً ${user.name}',
                subtitle: user.schoolName.isEmpty
                    ? 'إدارة الخدمات اليومية من مكان واحد'
                    : user.schoolName,
                action: data == null || data.year.isEmpty
                    ? 'العام ${user.year ?? ''}'.trim()
                    : 'العام ${data.year}',
              ),
              if (!ready)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (data == null)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('تعذر تحميل بيانات اللوحة.'),
                  ),
                )
              else ...[
                _StatsSection(data: data),
                const SizedBox(height: 16),
                if (data.hasStudentsPerClass)
                  _ChartCard(
                    title: 'توزيع الطلاب على المراحل',
                    child: _StudentsBarChart(data: data),
                  ),
                if (data.hasGenderData)
                  _ChartCard(
                    title: 'الذكور والإناث',
                    child: _GenderDonut(data: data),
                  ),
                if (data.hasAttendanceTrend)
                  _ChartCard(
                    title: 'نسبة الغياب اليومية',
                    subtitle: data.averageAbsenceLabel,
                    child: _AttendanceTrendChart(data: data),
                  ),
                if (data.hasFeesData)
                  _ChartCard(
                    title: 'الرسوم الدراسية',
                    subtitle:
                        'المفوتر ${data.currency.fmt(data.feesInvoiced)} · المدفوع ${data.currency.fmt(data.feesCollected)}',
                    child: _FeesDonut(data: data),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _DashboardData {
  const _DashboardData({
    required this.year,
    required this.currency,
    required this.students,
    required this.male,
    required this.female,
    required this.classes,
    required this.sections,
    required this.subjects,
    required this.semesters,
    required this.due,
    required this.paid,
    required this.expenses,
    required this.withdrawn,
    required this.classNames,
    required this.classCounts,
    required this.attendanceToday,
    required this.averageAbsence,
    required this.trendLabels,
    required this.trendRates,
    required this.feesInvoiced,
    required this.feesCollected,
    required this.feesOutstanding,
    required this.invoiceCount,
    required this.paidInvoices,
    required this.pendingNews,
    required this.unreadMessages,
    required this.debtors,
  });

  factory _DashboardData.fromJson(Map<String, dynamic> json) {
    List<String> names = const [];
    List<num> counts = const [];
    final namesRaw = json['class_names'];
    final countsRaw = json['class_student_counts'];
    if (namesRaw is List) {
      names = namesRaw.map((e) => e?.toString() ?? '').toList();
    }
    if (countsRaw is List) {
      counts = countsRaw.map((e) => (e as num?) ?? 0).toList();
    }
    List<String> trendLabels = const [];
    List<num> trendRates = const [];
    final tl = json['attendance_trend_labels'];
    final tr = json['attendance_trend_rates'];
    if (tl is List) {
      trendLabels = tl.map((e) => e?.toString() ?? '').toList();
    }
    if (tr is List) {
      trendRates = tr.map((e) => (e as num?) ?? 0).toList();
    }
    String currency = json['currency']?.toString() ?? 'د.ل';
    if (currency.isEmpty) {
      currency = 'د.ل';
    }
    final attendance = json['attendance_today'] is Map
        ? json['attendance_today'] as Map
        : const {};
    final fees = json['fees'] is Map ? json['fees'] as Map : const {};
    return _DashboardData(
      year: json['year']?.toString() ?? '',
      currency: currency,
      students: (json['student_count'] as num?)?.toInt() ?? 0,
      male: (json['male_count'] as num?)?.toInt() ?? 0,
      female: (json['female_count'] as num?)?.toInt() ?? 0,
      classes: (json['class_count'] as num?)?.toInt() ?? 0,
      sections: (json['section_count'] as num?)?.toInt() ?? 0,
      subjects: (json['subject_count'] as num?)?.toInt() ?? 0,
      semesters: 0,
      due: (fees['outstanding'] as num?)?.toDouble() ?? 0,
      paid: (fees['collected'] as num?)?.toDouble() ?? 0,
      expenses: 0,
      withdrawn: (json['deactivated_students'] as num?)?.toInt() ?? 0,
      classNames: names,
      classCounts: counts,
      attendanceToday: (attendance['present'] as num?)?.toInt() ?? 0,
      averageAbsence: (json['attendance_average_absence'] as num?)?.toDouble(),
      trendLabels: trendLabels,
      trendRates: trendRates,
      feesInvoiced: (fees['invoiced'] as num?)?.toDouble() ?? 0,
      feesCollected: (fees['collected'] as num?)?.toDouble() ?? 0,
      feesOutstanding: (fees['outstanding'] as num?)?.toDouble() ?? 0,
      invoiceCount: (fees['invoice_count'] as num?)?.toInt() ?? 0,
      paidInvoices: (fees['paid_invoices'] as num?)?.toInt() ?? 0,
      pendingNews: (json['pending_news'] as num?)?.toInt() ?? 0,
      unreadMessages: (json['unread_messages'] as num?)?.toInt() ?? 0,
      debtors: (fees['debtors'] as num?)?.toInt() ?? 0,
    );
  }

  final String year;
  final String currency;
  final int students;
  final int male;
  final int female;
  final int classes;
  final int sections;
  final int subjects;
  final int semesters;
  final double due;
  final double paid;
  final double expenses;
  final int withdrawn;
  final List<String> classNames;
  final List<num> classCounts;
  final int attendanceToday;
  final double? averageAbsence;
  final List<String> trendLabels;
  final List<num> trendRates;
  final double feesInvoiced;
  final double feesCollected;
  final double feesOutstanding;
  final int invoiceCount;
  final int paidInvoices;
  final int pendingNews;
  final int unreadMessages;
  final int debtors;

  bool get hasStudentsPerClass =>
      classNames.isNotEmpty && classCounts.length == classNames.length;
  bool get hasGenderData => male + female > 0;
  bool get hasAttendanceTrend => trendRates.length > 1;
  bool get hasFeesData => feesInvoiced > 0 || feesOutstanding > 0;
  String get averageAbsenceLabel => averageAbsence == null
      ? 'نسبة الغياب خلال الشهر الماضي'
      : 'متوسط الغياب ${_fmt(averageAbsence!)}%';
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
  const _StatsSection({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StatItem(
        'الطلاب',
        '${data.students}',
        'نشط ${data.students - data.withdrawn}',
      ),
      _StatItem(
        'المراحل الدراسية',
        '${data.classes}',
        'الفصول ${data.sections}',
      ),
      _StatItem('المواد', '${data.subjects}', 'معلمون ${data.classes}'),
      _StatItem(
        'المستحق',
        data.currency.fmt(data.due),
        'مدفوع ${data.currency.fmt(data.paid)}',
      ),
      _StatItem(
        'المنسحبون',
        '${data.withdrawn}',
        'رسائل غير مقروءة ${data.unreadMessages}',
      ),
      _StatItem(
        'الحضور اليوم',
        '${data.attendanceToday}',
        'بمتوسط غياب ${data.averageAbsence == null ? '—' : _fmt(data.averageAbsence!)}%',
      ),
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

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            SizedBox(height: 220, child: child),
          ],
        ),
      ),
    );
  }
}

class _StudentsBarChart extends StatelessWidget {
  const _StudentsBarChart({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.secondary;
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) =>
                  Text(_fmt(value), style: const TextStyle(fontSize: 10)),
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= data.classNames.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    data.classNames[i],
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < data.classCounts.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data.classCounts[i].toDouble(),
                  color: color,
                  width: 22,
                  borderRadius: const BorderRadius.all(Radius.circular(6)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _GenderDonut extends StatelessWidget {
  const _GenderDonut({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    final palette = [const Color(0xFF1B6B7A), const Color(0xFFE05D4E)];
    final total = data.male + data.female;
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 44,
                sectionsSpace: 3,
                sections: [
                  PieChartSectionData(
                    value: data.male.toDouble(),
                    color: palette[0],
                    radius: 44,
                    showTitle: false,
                  ),
                  PieChartSectionData(
                    value: data.female.toDouble(),
                    color: palette[1],
                    radius: 44,
                    showTitle: false,
                  ),
                ],
                centerSpaceColor: Colors.transparent,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DotLegend(
                color: palette[0],
                label: 'ذكور',
                value: data.male.toDouble(),
              ),
              const SizedBox(height: 12),
              _DotLegend(
                color: palette[1],
                label: 'إناث',
                value: data.female.toDouble(),
              ),
              const SizedBox(height: 16),
              Text(
                'الإجمالي $total',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AttendanceTrendChart extends StatelessWidget {
  const _AttendanceTrendChart({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFE05D4E);
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.trendRates.length - 1).toDouble(),
        minY: 0,
        maxY: _maxY(data.trendRates),
        borderData: FlBorderData(show: false),
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        lineTouchData: const LineTouchData(enabled: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, meta) =>
                  Text(_fmt(value), style: const TextStyle(fontSize: 10)),
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 7,
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= data.trendLabels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    data.trendLabels[i],
                    style: const TextStyle(fontSize: 9),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < data.trendRates.length; i++)
                FlSpot(i.toDouble(), data.trendRates[i].toDouble()),
            ],
            isCurved: true,
            color: color,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: color.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }

  double _maxY(List<num> values) {
    var max = 0.0;
    for (final value in values) {
      final v = value.toDouble();
      if (v > max) {
        max = v;
      }
    }
    return max <= 0 ? 10 : max * 1.2;
  }
}

class _FeesDonut extends StatelessWidget {
  const _FeesDonut({required this.data});

  final _DashboardData data;

  @override
  Widget build(BuildContext context) {
    final collected = data.feesCollected;
    final outstanding = data.feesOutstanding;
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: SizedBox(
            height: 180,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 44,
                sectionsSpace: 3,
                sections: [
                  PieChartSectionData(
                    value: collected,
                    color: const Color(0xFF1B6B7A),
                    radius: 44,
                    showTitle: false,
                  ),
                  PieChartSectionData(
                    value: outstanding,
                    color: const Color(0xFFE05D4E),
                    radius: 44,
                    showTitle: false,
                  ),
                ],
                centerSpaceColor: Colors.transparent,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DotLegend(
                color: const Color(0xFF1B6B7A),
                label: 'مدفوع',
                value: data.feesCollected,
                currency: data.currency,
              ),
              const SizedBox(height: 12),
              _DotLegend(
                color: const Color(0xFFE05D4E),
                label: 'مستحق',
                value: data.feesOutstanding,
                currency: data.currency,
              ),
              const SizedBox(height: 16),
              Text(
                'فاتورة من ${data.invoiceCount} مدفوعة',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DotLegend extends StatelessWidget {
  const _DotLegend({
    required this.color,
    required this.label,
    required this.value,
    this.currency = '',
  });

  final Color color;
  final String label;
  final double value;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Text(
          currency.isEmpty ? _fmt(value) : currency.fmt(value),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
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
  return value.toStringAsFixed(1);
}

extension _CurrencyFmt on String {
  String fmt(num value) {
    if (value == value.roundToDouble()) {
      return '${value.toInt()} $this';
    }
    return '${value.toStringAsFixed(2)} $this';
  }
}
