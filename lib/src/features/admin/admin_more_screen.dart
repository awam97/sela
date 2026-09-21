import 'package:flutter/material.dart';

import '../../auth/auth_controller.dart';
import '../shared/events_screen.dart';
import 'admin_academics_screen.dart';
import 'admin_exams_screen.dart';
import 'admin_expenses_screen.dart';
import 'admin_invoices_screen.dart';
import 'admin_report_marks_screen.dart';
import 'admin_student_marks_screen.dart';

class AdminMoreScreen extends StatelessWidget {
  const AdminMoreScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.school_outlined),
            title: const Text('الإعدادات الأكاديمية'),
            subtitle: const Text('الفصول والشُعب والمواد والفصول الدراسية'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminAcademicsScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.assignment_turned_in_outlined),
            title: const Text('الامتحانات الشهرية'),
            subtitle: const Text('إدارة الامتحانات وترصيد درجاتها'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminExamsScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.grading_outlined),
            title: const Text('استمارة الدرجات'),
            subtitle: const Text('درجات الشهادة للفصول والمواد'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminReportMarksScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_search_outlined),
            title: const Text('درجات الطالب'),
            subtitle: const Text('استعراض درجات طالب محدد'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminStudentMarksScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('الأقساط والمدفوعات'),
            subtitle: const Text('أقساط الطلاب والرسوم الدراسية'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminInvoicesScreen(apiClient: controller.apiClient),
                ),
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.business_center_outlined),
            title: const Text('المصروفات'),
            subtitle: const Text('مصاريف المدرسة اليومية وفئاتها'),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      AdminExpensesScreen(apiClient: controller.apiClient),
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
