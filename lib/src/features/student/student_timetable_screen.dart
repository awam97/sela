import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentTimetableScreen extends StatelessWidget {
  const StudentTimetableScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('student/timetable'),
      builder: (context, data) {
        final periods = (data['periods'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (periods.isEmpty) const DetailCard(title: 'لا يوجد جدول'),
            for (final period in periods.cast<Map>())
              DetailCard(
                title: period['subject']?.toString() ?? '',
                subtitle: '${period['start'] ?? ''} - ${period['end'] ?? ''}',
                trailing: period['day']?.toString(),
              ),
          ],
        );
      },
    );
  }
}
