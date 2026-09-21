import 'package:flutter/material.dart';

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

enum AdminServiceCategory { students, exams, finance }

class AdminServicesScreen extends StatelessWidget {
  const AdminServicesScreen({
    required this.apiClient,
    required this.category,
    super.key,
  });

  final ApiClient apiClient;
  final AdminServiceCategory category;

  @override
  Widget build(BuildContext context) {
    final data = _categoryData(category, apiClient);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _CategoryHeader(
          title: data.title,
          subtitle: data.subtitle,
          icon: data.icon,
          color: data.color,
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: data.services.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, index) {
            final service = data.services[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => service.screen),
                  );
                },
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
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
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
        ),
      ],
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

_CategoryData _categoryData(
  AdminServiceCategory category,
  ApiClient apiClient,
) {
  return switch (category) {
    AdminServiceCategory.students => _CategoryData(
      title: 'شؤون الطلبة',
      subtitle: 'إدارة الطلاب والحضور والملف الأكاديمي والتواصل.',
      icon: Icons.groups_outlined,
      color: const Color(0xFF215663),
      services: [
        _ServiceData(
          title: 'الطلاب',
          subtitle: 'الملفات والتسجيل',
          icon: Icons.groups_outlined,
          color: const Color(0xFF215663),
          screen: AdminStudentsScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'الحضور',
          subtitle: 'اليومي والتقارير',
          icon: Icons.fact_check_outlined,
          color: const Color(0xFF2D7D62),
          screen: AdminAttendanceScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'الأكاديمي',
          subtitle: 'المراحل والفصول والمواد',
          icon: Icons.school_outlined,
          color: const Color(0xFF7B5B2E),
          screen: AdminAcademicsScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'الرسائل',
          subtitle: 'التواصل المدرسي',
          icon: Icons.mail_outline,
          color: const Color(0xFF1B6B7A),
          screen: MessagesScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'الأحداث',
          subtitle: 'إعلانات ومواعيد',
          icon: Icons.event_outlined,
          color: const Color(0xFF3E6B4F),
          screen: EventsScreen(apiClient: apiClient),
        ),
      ],
    ),
    AdminServiceCategory.exams => _CategoryData(
      title: 'شؤون الامتحانات',
      subtitle: 'إدارة الامتحانات الشهرية والشهادة واستعراض الدرجات.',
      icon: Icons.assignment_turned_in_outlined,
      color: const Color(0xFF8A4F3D),
      services: [
        _ServiceData(
          title: 'الامتحانات',
          subtitle: 'الشهرية والدرجات',
          icon: Icons.assignment_turned_in_outlined,
          color: const Color(0xFF8A4F3D),
          screen: AdminExamsScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'استمارة الدرجات',
          subtitle: 'الشهادة والمراحل',
          icon: Icons.grading_outlined,
          color: const Color(0xFF496A9A),
          screen: AdminReportMarksScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'درجات طالب',
          subtitle: 'بحث واستعراض',
          icon: Icons.person_search_outlined,
          color: const Color(0xFF5C6B73),
          screen: AdminStudentMarksScreen(apiClient: apiClient),
        ),
      ],
    ),
    AdminServiceCategory.finance => _CategoryData(
      title: 'الشؤون المالية',
      subtitle: 'الأقساط والمدفوعات والمصروفات اليومية.',
      icon: Icons.account_balance_wallet_outlined,
      color: const Color(0xFF9A6A20),
      services: [
        _ServiceData(
          title: 'الأقساط',
          subtitle: 'المدفوعات والمستحقات',
          icon: Icons.receipt_long_outlined,
          color: const Color(0xFF9A6A20),
          screen: AdminInvoicesScreen(apiClient: apiClient),
        ),
        _ServiceData(
          title: 'المصروفات',
          subtitle: 'الصرف والفئات',
          icon: Icons.business_center_outlined,
          color: const Color(0xFF6C5A8D),
          screen: AdminExpensesScreen(apiClient: apiClient),
        ),
      ],
    ),
  };
}

class _CategoryData {
  const _CategoryData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.services,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<_ServiceData> services;
}

class _ServiceData {
  const _ServiceData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.screen,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget screen;
}
