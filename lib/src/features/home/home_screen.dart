import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/app_strings.dart';
import '../admin/admin_attendance_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../admin/admin_more_screen.dart';
import '../admin/admin_students_screen.dart';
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
                  AppStrings.students,
                  AppStrings.attendance,
                  AppStrings.messages,
                  AppStrings.more,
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
                  AdminStudentsScreen(apiClient: controller.apiClient),
                  AdminAttendanceScreen(apiClient: controller.apiClient),
                  MessagesScreen(apiClient: controller.apiClient),
                  AdminMoreScreen(controller: controller),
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
          for (final tab in tabs)
            NavigationDestination(icon: const Icon(Icons.circle), label: tab),
        ],
      ),
    );
  }
}
