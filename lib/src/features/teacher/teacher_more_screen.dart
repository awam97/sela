import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../shared/events_screen.dart';
import 'teacher_assignments_screen.dart';

class TeacherMoreScreen extends StatelessWidget {
  const TeacherMoreScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.groups_outlined),
            title: const Text('الفصول والمواد'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      TeacherAssignmentsScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.event_outlined),
            title: const Text('الأحداث'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EventsScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('تسجيل الخروج'),
            onTap: controller.logout,
          ),
        ),
      ],
    );
  }
}
