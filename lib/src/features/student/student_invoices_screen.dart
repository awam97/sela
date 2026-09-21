import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentInvoicesScreen extends StatelessWidget {
  const StudentInvoicesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('student/invoices'),
      builder: (context, data) {
        final invoices = (data['invoices'] as List? ?? const []);
        final currency = data['currency']?.toString() ?? '';
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DetailCard(
              title: 'إجمالي المستحق',
              trailing: '${data['total_due'] ?? 0} $currency',
            ),
            for (final invoice in invoices.cast<Map>())
              DetailCard(
                title: invoice['title']?.toString() ?? '',
                subtitle: invoice['description']?.toString(),
                trailing: '${invoice['due'] ?? 0} $currency',
                children: [
                  const SizedBox(height: 10),
                  Text('المدفوع: ${invoice['paid'] ?? 0} $currency'),
                ],
              ),
          ],
        );
      },
    );
  }
}
