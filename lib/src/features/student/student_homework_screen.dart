import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentHomeworkScreen extends StatelessWidget {
  const StudentHomeworkScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('student/homework'),
      builder: (context, data) {
        final items = (data['homework'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (items.isEmpty) const DetailCard(title: 'لا توجد واجبات'),
            for (final item in items.cast<Map>())
              DetailCard(
                title: item['title']?.toString() ?? '',
                subtitle: item['description']?.toString(),
                trailing: item['due']?.toString(),
                children: [
                  const SizedBox(height: 10),
                  Text(item['subject']?.toString() ?? ''),
                ],
              ),
          ],
        );
      },
    );
  }
}
