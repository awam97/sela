import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/app_strings.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_more_screen.dart';
import '../admin/admin_services_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import '../student/student_home_screen.dart';
import '../student/student_homework_screen.dart';
import '../student/student_marks_screen.dart';
import '../student/student_more_screen.dart';
import '../student/student_timetable_screen.dart';
import '../teacher/teacher_attendance_screen.dart';
import '../teacher/teacher_home_screen.dart';
import '../teacher/teacher_homework_screen.dart';
import '../teacher/teacher_more_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final user = controller.user!;
    final isStaff = user.type == 'admin' || user.type == 'super';
    final isAdmin = user.type == 'admin';
    final tabs = isStaff
        ? isAdmin
              ? const [
                  AppStrings.home,
                  'شؤون الطلبة',
                  'شؤون الامتحانات',
                  'الشؤون المالية',
                  'ملفي الشخصي',
                ]
              : const [AppStrings.home, AppStrings.messages, AppStrings.more]
        : user.type == 'teacher'
        ? const [
            AppStrings.home,
            AppStrings.attendance,
            AppStrings.homework,
            AppStrings.messages,
            AppStrings.more,
          ]
        : const [
            AppStrings.home,
            AppStrings.timetable,
            AppStrings.homework,
            AppStrings.grades,
            AppStrings.more,
          ];
    final pages = isStaff
        ? isAdmin
              ? <Widget>[
                  AdminDashboardScreen(controller: controller),
                  AdminServicesScreen(
                    apiClient: controller.apiClient,
                    category: AdminServiceCategory.students,
                  ),
                  AdminServicesScreen(
                    apiClient: controller.apiClient,
                    category: AdminServiceCategory.exams,
                  ),
                  AdminServicesScreen(
                    apiClient: controller.apiClient,
                    category: AdminServiceCategory.finance,
                  ),
                  ProfileScreen(controller: controller),
                ]
              : <Widget>[
                  EventsScreen(apiClient: controller.apiClient),
                  MessagesScreen(apiClient: controller.apiClient),
                  AdminMoreScreen(controller: controller),
                ]
        : user.type == 'teacher'
        ? <Widget>[
            TeacherHomeScreen(apiClient: controller.apiClient),
            TeacherAttendanceScreen(apiClient: controller.apiClient),
            TeacherHomeworkScreen(apiClient: controller.apiClient),
            MessagesScreen(apiClient: controller.apiClient),
            TeacherMoreScreen(controller: controller),
          ]
        : <Widget>[
            StudentHomeScreen(apiClient: controller.apiClient),
            StudentTimetableScreen(apiClient: controller.apiClient),
            StudentHomeworkScreen(apiClient: controller.apiClient),
            StudentMarksScreen(apiClient: controller.apiClient),
            StudentMoreScreen(controller: controller),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${AppStrings.welcome} ${user.name}'),
        actions: [
          TextButton(
            onPressed: controller.busy ? null : controller.logout,
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          for (var i = 0; i < tabs.length; i++)
            _destination(tabs[i], i, user.name),
        ],
      ),
    );
  }

  NavigationDestination _destination(String label, int index, String userName) {
    final icon = switch (label) {
      AppStrings.home => Icons.home_outlined,
      AppStrings.timetable => Icons.calendar_month_outlined,
      AppStrings.homework => Icons.assignment_outlined,
      AppStrings.grades => Icons.workspace_premium_outlined,
      AppStrings.attendance => Icons.fact_check_outlined,
      AppStrings.messages => Icons.mail_outline,
      AppStrings.students => Icons.groups_outlined,
      'شؤون الطلبة' => Icons.groups_outlined,
      'شؤون الامتحانات' => Icons.assignment_turned_in_outlined,
      'الشؤون المالية' => Icons.account_balance_wallet_outlined,
      AppStrings.more => Icons.more_horiz,
      _ => Icons.circle_outlined,
    };
    if (label == 'ملفي الشخصي') {
      final initial = userName.trim().isEmpty ? 'س' : userName.trim()[0];
      return NavigationDestination(
        icon: CircleAvatar(radius: 13, child: Text(initial)),
        selectedIcon: CircleAvatar(radius: 14, child: Text(initial)),
        label: label,
      );
    }
    return NavigationDestination(
      icon: Icon(icon),
      selectedIcon: Icon(icon),
      label: label,
    );
  }
}
