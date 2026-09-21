import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('student/home'),
      builder: (context, data) {
        final today = (data['today'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DetailCard(
              title: 'ملخص اليوم',
              subtitle:
                  'الواجبات: ${data['homework_count'] ?? 0} | المستحق: ${data['total_due'] ?? 0} ${data['currency'] ?? ''}',
              trailing: 'رسائل ${data['unread_messages'] ?? 0}',
            ),
            Text('جدول اليوم', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (today.isEmpty) const DetailCard(title: 'لا توجد حصص اليوم'),
            for (final period in today.cast<Map>())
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
