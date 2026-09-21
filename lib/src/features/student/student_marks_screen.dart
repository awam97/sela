import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class StudentMarksScreen extends StatelessWidget {
  const StudentMarksScreen({required this.apiClient, this.loader, super.key});

  final ApiClient apiClient;
  final Future<Map<String, dynamic>> Function()? loader;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: loader ?? () => apiClient.getMap('student/marks'),
      builder: (context, data) {
        final exams = (data['exams'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (exams.isEmpty) const DetailCard(title: 'لا توجد درجات'),
            for (final exam in exams.cast<Map>())
              DetailCard(
                title: exam['name']?.toString() ?? '',
                trailing: '${exam['percent'] ?? '-'}%',
                subtitle:
                    'المجموع: ${exam['obtained'] ?? 0} / ${exam['max'] ?? 0}',
                children: [
                  const SizedBox(height: 12),
                  for (final subject
                      in (exam['subjects'] as List? ?? const []).cast<Map>())
                    _SubjectMark(subject: subject),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _SubjectMark extends StatelessWidget {
  const _SubjectMark({required this.subject});

  final Map subject;

  @override
  Widget build(BuildContext context) {
    final passed = subject['passed'] == true;
    final hasMark = subject['has_mark'] == true;
    final color = !hasMark
        ? Theme.of(context).colorScheme.outline
        : passed
        ? Colors.green.shade700
        : Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Expanded(child: Text(subject['name']?.toString() ?? '')),
          Text(
            hasMark
                ? '${subject['obtained']} / ${subject['max']}'
                : 'بدون درجة',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
