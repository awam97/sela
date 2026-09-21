import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../../core/api_client.dart';
import '../../core/app_strings.dart';
import '../student/student_home_screen.dart';
import '../student/student_homework_screen.dart';
import '../student/student_marks_screen.dart';
import '../student/student_more_screen.dart';
import '../student/student_timetable_screen.dart';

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
    final tabs = user.type == 'teacher'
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
    final pages = user.type == 'teacher'
        ? <Widget>[
            _TeacherPlaceholder(controller: controller),
            _TeacherPlaceholder(controller: controller),
            _TeacherPlaceholder(controller: controller),
            _TeacherPlaceholder(controller: controller),
            StudentMoreScreen(controller: controller),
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

class _TeacherPlaceholder extends StatelessWidget {
  const _TeacherPlaceholder({required this.controller});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _SummaryCard(user: controller.user!),
        const SizedBox(height: 18),
        Text(
          AppStrings.teacherReady,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.user});

  final ApiUser user;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.schoolName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(user.year ?? ''),
            if (user.className != null) Text(user.className!),
            if (user.sectionName != null) Text(user.sectionName!),
          ],
        ),
      ),
    );
  }
}
