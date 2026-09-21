import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentAttendanceScreen extends StatelessWidget {
  const StudentAttendanceScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    final month = DateTime.now();
    final monthText = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    return AsyncSection(
      loader: () => apiClient.getMap(
        'student/attendance',
        queryParameters: {'month': monthText},
      ),
      builder: (context, data) {
        final records = (data['records'] as List? ?? const []);
        final counts = data['counts'] as Map? ?? const {};
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DetailCard(
              title: 'حضور الشهر',
              subtitle:
                  'حاضر: ${counts['present'] ?? 0} | غائب: ${counts['absent'] ?? 0} | متأخر: ${counts['late'] ?? 0}',
            ),
            for (final record in records.cast<Map>())
              DetailCard(
                title: record['date']?.toString() ?? '',
                trailing: _label(record['status']?.toString()),
                subtitle: record['notes']?.toString(),
              ),
          ],
        );
      },
    );
  }

  String _label(String? status) {
    return switch (status) {
      'absent' => 'غائب',
      'late' => 'متأخر',
      _ => 'حاضر',
    };
  }
}
