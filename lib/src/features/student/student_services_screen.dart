import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../profile/profile_screen.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import '../shared/services_grid.dart';
import 'student_attendance_screen.dart';
import 'student_homework_screen.dart';
import 'student_invoices_screen.dart';
import 'student_marks_screen.dart';
import 'student_timetable_screen.dart';

/// The student's services grid, mirroring the web's student sidebar.
class StudentServicesScreen extends StatelessWidget {
  const StudentServicesScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final api = controller.apiClient;
    return ServicesGrid(
      heroTitle: 'خدمات الطالب',
      heroSubtitle: 'جدولك وواجباتك ودرجاتك في مكان واحد.',
      heroIcon: Icons.school_outlined,
      sections: [
        ServicesSection(
          title: 'الدراسة',
          icon: Icons.menu_book_outlined,
          color: const Color(0xFF215663),
          services: [
            ServiceItem(
              title: 'جدول الحصص',
              subtitle: 'مواعيد الحصص اليومية',
              icon: Icons.calendar_month_outlined,
              color: const Color(0xFF215663),
              screen: StudentTimetableScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الواجبات المنزلية',
              subtitle: 'واجباتي وتسليمها',
              icon: Icons.assignment_outlined,
              color: const Color(0xFF2D7D62),
              screen: StudentHomeworkScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'درجاتي',
              subtitle: 'نتائجي وتقاريـري',
              icon: Icons.workspace_premium_outlined,
              color: const Color(0xFF496A9A),
              screen: StudentMarksScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'حضوري وغيابي',
              subtitle: 'سجل الحضور',
              icon: Icons.fact_check_outlined,
              color: const Color(0xFF7B5B2E),
              screen: StudentAttendanceScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'الشؤون المالية',
          icon: Icons.account_balance_wallet_outlined,
          color: const Color(0xFF9A6A20),
          services: [
            ServiceItem(
              title: 'الأقساط المالية',
              subtitle: 'القسط الأول والأقساط التالية',
              icon: Icons.receipt_long_outlined,
              color: const Color(0xFF9A6A20),
              screen: StudentInvoicesScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'التواصل',
          icon: Icons.campaign_outlined,
          color: const Color(0xFF1B6B7A),
          services: [
            ServiceItem(
              title: 'الرسائل',
              subtitle: 'التواصل المدرسي',
              icon: Icons.mail_outline,
              color: const Color(0xFF1B6B7A),
              screen: MessagesScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الأحداث',
              subtitle: 'إعلانات ومواعيد',
              icon: Icons.event_outlined,
              color: const Color(0xFFA07D3F),
              screen: EventsScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'حسابي',
          icon: Icons.person_outline,
          color: const Color(0xFF5C5B8D),
          services: [
            ServiceItem(
              title: 'ملفي الشخصي',
              subtitle: 'بيانات الحساب وكلمة المرور',
              icon: Icons.badge_outlined,
              color: const Color(0xFF5C5B8D),
              screen: ProfileScreen(controller: controller),
            ),
          ],
        ),
      ],
    );
  }
}
