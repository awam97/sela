import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../shared/events_screen.dart';
import '../shared/messages_screen.dart';
import 'student_attendance_screen.dart';
import 'student_invoices_screen.dart';

class StudentMoreScreen extends StatelessWidget {
  const StudentMoreScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _MoreTile(
          title: 'الحضور',
          icon: Icons.fact_check_outlined,
          builder: (_) =>
              StudentAttendanceScreen(apiClient: controller.apiClient),
        ),
        _MoreTile(
          title: 'الفواتير',
          icon: Icons.receipt_long_outlined,
          builder: (_) =>
              StudentInvoicesScreen(apiClient: controller.apiClient),
        ),
        _MoreTile(
          title: 'الرسائل',
          icon: Icons.chat_bubble_outline,
          builder: (_) => MessagesScreen(apiClient: controller.apiClient),
        ),
        _MoreTile(
          title: 'الأحداث',
          icon: Icons.event_outlined,
          builder: (_) => EventsScreen(apiClient: controller.apiClient),
        ),
        _MoreTile(
          title: 'تسجيل الخروج',
          icon: Icons.logout,
          onTap: controller.logout,
        ),
      ],
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.title,
    required this.icon,
    this.builder,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final WidgetBuilder? builder;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        onTap:
            onTap ??
            () {
              Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: builder!));
            },
      ),
    );
  }
}
