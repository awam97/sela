import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../profile/profile_screen.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import '../shared/services_grid.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_homework_screen.dart';

/// The teacher's services grid, mirroring the web's teacher sidebar.
class TeacherServicesScreen extends StatelessWidget {
  const TeacherServicesScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final api = controller.apiClient;
    return ServicesGrid(
      heroTitle: 'خدمات المعلم',
      heroSubtitle: 'فصولك وموادك وواجباتك في مكان واحد.',
      heroIcon: Icons.co_present_outlined,
      sections: [
        ServicesSection(
          title: 'التدريس',
          icon: Icons.school_outlined,
          color: const Color(0xFF215663),
          services: [
            ServiceItem(
              title: 'الفصول والمواد',
              subtitle: 'الفصول والمواد المكلف بها',
              icon: Icons.class_outlined,
              color: const Color(0xFF215663),
              screen: TeacherAssignmentsScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الواجبات المنزلية',
              subtitle: 'إضافة الواجبات ومتابعتها',
              icon: Icons.assignment_outlined,
              color: const Color(0xFF2D7D62),
              screen: TeacherHomeworkScreen(apiClient: api),
            ),
            ServiceItem(
              title: 'الحضور',
              subtitle: 'تسجيل حضور الطلاب',
              icon: Icons.fact_check_outlined,
              color: const Color(0xFF7B5B2E),
              screen: TeacherAttendanceScreen(apiClient: api),
            ),
          ],
        ),
        ServicesSection(
          title: 'التواصل',
          icon: Icons.campaign_outlined,
          color: const Color(0xFF1B6B7A),
          services: [
            ServiceItem(
              title: 'المراسلات',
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
          color: const Color(0xFF496A9A),
          services: [
            ServiceItem(
              title: 'ملفي الشخصي',
              subtitle: 'بيانات الحساب وكلمة المرور',
              icon: Icons.badge_outlined,
              color: const Color(0xFF496A9A),
              screen: ProfileScreen(controller: controller),
            ),
          ],
        ),
      ],
    );
  }
}
