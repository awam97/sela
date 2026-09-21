import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('teacher/home'),
      builder: (context, data) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DetailCard(
              title: 'ملخص المعلم',
              subtitle: 'الفصول: ${data['assignments_count'] ?? 0}',
              trailing: 'رسائل ${data['unread_messages'] ?? 0}',
            ),
          ],
        );
      },
    );
  }
}
