import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class TeacherAssignmentsScreen extends StatelessWidget {
  const TeacherAssignmentsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('teacher/assignments'),
      builder: (context, data) {
        final assignments = (data['assignments'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (assignments.isEmpty) const DetailCard(title: 'لا توجد فصول'),
            for (final item in assignments.cast<Map>())
              DetailCard(
                title: item['class_name']?.toString() ?? '',
                subtitle:
                    '${item['section_name'] ?? ''} | ${item['subject'] ?? ''}',
              ),
          ],
        );
      },
    );
  }
}
