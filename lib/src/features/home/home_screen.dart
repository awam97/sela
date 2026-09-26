import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/app_strings.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_services_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import '../shared/user_avatar.dart';
import '../student/student_home_screen.dart';
import '../student/student_homework_screen.dart';
import '../student/student_marks_screen.dart';
import '../student/student_services_screen.dart';
import '../student/student_timetable_screen.dart';
import '../teacher/teacher_attendance_screen.dart';
import '../teacher/teacher_home_screen.dart';
import '../teacher/teacher_homework_screen.dart';
import '../teacher/teacher_services_screen.dart';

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
    final isAdmin = user.type == 'admin';
    final isSuper = user.type == 'super';
    final tabs = isAdmin
        ? const [
            AppStrings.home,
            AppStrings.services,
            AppStrings.messages,
            AppStrings.profile,
          ]
        : isSuper
        ? const [AppStrings.home, AppStrings.messages, AppStrings.more]
        : user.type == 'teacher'
        ? const [
            AppStrings.home,
            AppStrings.attendance,
            AppStrings.homework,
            AppStrings.messages,
            AppStrings.services,
          ]
        : const [
            AppStrings.home,
            AppStrings.timetable,
            AppStrings.homework,
            AppStrings.grades,
            AppStrings.services,
          ];
    final pages = isAdmin
        ? <Widget>[
            AdminDashboardScreen(controller: controller),
            AdminServicesScreen(controller: controller),
            MessagesScreen(apiClient: controller.apiClient),
            ProfileScreen(controller: controller),
          ]
        : isSuper
        ? <Widget>[
            EventsScreen(apiClient: controller.apiClient),
            MessagesScreen(apiClient: controller.apiClient),
            AdminServicesScreen(controller: controller),
          ]
        : user.type == 'teacher'
        ? <Widget>[
            TeacherHomeScreen(apiClient: controller.apiClient),
            TeacherAttendanceScreen(apiClient: controller.apiClient),
            TeacherHomeworkScreen(apiClient: controller.apiClient),
            MessagesScreen(apiClient: controller.apiClient),
            TeacherServicesScreen(controller: controller),
          ]
        : <Widget>[
            StudentHomeScreen(apiClient: controller.apiClient),
            StudentTimetableScreen(apiClient: controller.apiClient),
            StudentHomeworkScreen(apiClient: controller.apiClient),
            StudentMarksScreen(apiClient: controller.apiClient),
            StudentServicesScreen(controller: controller),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${AppStrings.welcome} ${user.name}'),
        actions: [
          TextButton(
            onPressed: controller.busy ? null : controller.logout,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text(AppStrings.logout),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          for (var i = 0; i < tabs.length; i++) _destination(tabs[i], i, user),
        ],
      ),
    );
  }

  NavigationDestination _destination(String label, int index, dynamic user) {
    final icon = switch (label) {
      AppStrings.home => Icons.home_outlined,
      AppStrings.timetable => Icons.calendar_month_outlined,
      AppStrings.homework => Icons.assignment_outlined,
      AppStrings.grades => Icons.workspace_premium_outlined,
      AppStrings.attendance => Icons.fact_check_outlined,
      AppStrings.messages => Icons.mail_outline,
      AppStrings.services => Icons.grid_view_outlined,
      AppStrings.more => Icons.more_horiz,
      _ => Icons.circle_outlined,
    };
    if (label == AppStrings.profile) {
      return NavigationDestination(
        icon: UserAvatar(name: user.name, photoUrl: user.photoUrl, radius: 13),
        selectedIcon: UserAvatar(
          name: user.name,
          photoUrl: user.photoUrl,
          radius: 14,
        ),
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
