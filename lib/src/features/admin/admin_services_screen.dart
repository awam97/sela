import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../profile/profile_screen.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import '../shared/services_grid.dart';
import 'admin_attendance_screen.dart';
import 'admin_classes_screen.dart';
import 'admin_exams_screen.dart';
import 'admin_expenses_screen.dart';
import 'admin_invoices_screen.dart';
import 'admin_report_marks_screen.dart';
import 'admin_sections_screen.dart';
import 'admin_semesters_screen.dart';
import 'admin_student_edit_screen.dart';
import 'admin_student_marks_screen.dart';
import 'admin_students_screen.dart';
import 'admin_subjects_screen.dart';

/// The admin's services grid: the same categories as the web's admin sidebar
/// (البيانات الأساسية، شؤون الطلبة، الامتحانات والتقييم، الشؤون المالية،
/// التواصل والمحتوى).
class AdminServicesScreen extends StatelessWidget {
  const AdminServicesScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final api = controller.apiClient;
    return ServicesGrid(
      heroTitle: 'خدمات الإدارة',
      heroSubtitle: 'كل خدمات الموقع متاحة الآن على هاتفك.',
      heroIcon: Icons.dashboard_customize_outlined,
      sections: [
        ServicesSection(
          title: 'البيانات الأساسية',
          icon: Icons.menu_book_outlined,
          color: const Color(0xFF215663),
          services: [
            ServiceItem(
              title: 'المراحل الدراسية',
              subtitle: 'المراحل ونظام الدرجات والرسوم',
              icon: Icons.school_outlined,
              color: const Color(0xFF215663),
              screen: AdminClassesScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الفصول الدراسية',
              subtitle: 'فصول كل مرحلة',
              icon: Icons.view_week_outlined,
              color: const Color(0xFF2D7D62),
              screen: AdminSectionsScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'المواد الدراسية',
              subtitle: 'نسب ودرجات المواد',
              icon: Icons.auto_stories_outlined,
              color: const Color(0xFF7B5B2E),
              screen: AdminSubjectsScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الفترات الدراسية',
              subtitle: 'فترات استمارة الدرجات',
              icon: Icons.calendar_month_outlined,
              color: const Color(0xFF1B6B7A),
              screen: AdminSemestersScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'تسجيل طالب',
              subtitle: 'إضافة طالب جديد',
              icon: Icons.person_add_alt,
              color: const Color(0xFF3E6B4F),
              screen: AdminStudentEditScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الطلاب والبحث',
              subtitle: 'البحث والفلاتر والملفات',
              icon: Icons.manage_search_outlined,
              color: const Color(0xFF5C5B8D),
              screen: AdminStudentsScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'شؤون الطلبة',
          icon: Icons.groups_outlined,
          color: const Color(0xFF8A4F3D),
          services: [
            ServiceItem(
              title: 'الحضور',
              subtitle: 'اليومي والتقارير',
              icon: Icons.fact_check_outlined,
              color: const Color(0xFF8A4F3D),
              screen: AdminAttendanceScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'الامتحانات والتقييم',
          icon: Icons.assignment_turned_in_outlined,
          color: const Color(0xFF496A9A),
          services: [
            ServiceItem(
              title: 'الامتحانات',
              subtitle: 'الشهرية والدرجات',
              icon: Icons.assignment_turned_in_outlined,
              color: const Color(0xFF496A9A),
              screen: AdminExamsScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'استمارة الدرجات',
              subtitle: 'الشهادة والمراحل',
              icon: Icons.grading_outlined,
              color: const Color(0xFF5C6B73),
              screen: AdminReportMarksScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'درجات طالب',
              subtitle: 'بحث واستعراض',
              icon: Icons.person_search_outlined,
              color: const Color(0xFF6C5A8D),
              screen: AdminStudentMarksScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'الشؤون المالية',
          icon: Icons.account_balance_wallet_outlined,
          color: const Color(0xFF9A6A20),
          services: [
            ServiceItem(
              title: 'الأقساط',
              subtitle: 'المدفوعات والمستحقات',
              icon: Icons.receipt_long_outlined,
              color: const Color(0xFF9A6A20),
              screen: AdminInvoicesScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'المصروفات',
              subtitle: 'الصرف والفئات',
              icon: Icons.business_center_outlined,
              color: const Color(0xFF6C5A8D),
              screen: AdminExpensesScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'التواصل والمحتوى',
          icon: Icons.campaign_outlined,
          color: const Color(0xFFA07D3F),
          services: [
            ServiceItem(
              title: 'الأحداث',
              subtitle: 'إعلانات ومواعيد',
              icon: Icons.event_outlined,
              color: const Color(0xFFA07D3F),
              screen: EventsScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الرسائل',
              subtitle: 'التواصل المدرسي',
              icon: Icons.mail_outline,
              color: const Color(0xFF1B6B7A),
              screen: MessagesScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'حسابي',
          icon: Icons.person_outline,
          color: const Color(0xFF215663),
          services: [
            ServiceItem(
              title: 'ملفي الشخصي',
              subtitle: 'بيانات الحساب وكلمة المرور',
              icon: Icons.badge_outlined,
              color: const Color(0xFF215663),
              screen: ProfileScreen(controller: controller),
            ),
          ],
        ),
      ],
    );
  }
}
