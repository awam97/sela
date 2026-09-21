import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'async_section.dart';
import 'detail_card.dart';

class EventsScreen extends StatelessWidget {
  const EventsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأحداث')),
      body: AsyncSection(
        loader: () => apiClient.getMap('events'),
        builder: (context, data) {
          final events = (data['events'] as List? ?? const []);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (events.isEmpty) const DetailCard(title: 'لا توجد أحداث'),
              for (final event in events.cast<Map>())
                DetailCard(
                  title: event['title']?.toString() ?? '',
                  subtitle: event['description']?.toString(),
                  trailing: event['from']?.toString(),
                ),
            ],
          );
        },
      ),
    );
  }
}
