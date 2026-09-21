import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/async_section.dart';
import '../shared/detail_card.dart';

class TeacherHomeworkScreen extends StatefulWidget {
  const TeacherHomeworkScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<TeacherHomeworkScreen> createState() => _TeacherHomeworkScreenState();
}

class _TeacherHomeworkScreenState extends State<TeacherHomeworkScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() =>
      widget.apiClient.getMap('teacher/homework');

  Future<void> _delete(String code) async {
    await widget.apiClient.deleteMap('teacher/homework/$code');
    setState(() => _future = _load());
  }

  Future<void> _create() async {
    final created = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _HomeworkForm(),
    );
    if (created == null) {
      return;
    }
    await widget.apiClient.postMap('teacher/homework', data: created);
    setState(() => _future = _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AsyncSection(
        loader: () => _future,
        builder: (context, data) {
          final items = (data['homework'] as List? ?? const []);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (items.isEmpty) const DetailCard(title: 'لا توجد واجبات'),
              for (final item in items.cast<Map>())
                Dismissible(
                  key: ValueKey(item['code']),
                  direction: DismissDirection.endToStart,
                  background: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('حذف'),
                      ),
                    ),
                  ),
                  onDismissed: (_) => _delete(item['code']?.toString() ?? ''),
                  child: DetailCard(
                    title: item['title']?.toString() ?? '',
                    subtitle: item['description']?.toString(),
                    trailing: item['due']?.toString(),
                    children: [
                      const SizedBox(height: 10),
                      Text(item['subject']?.toString() ?? ''),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('واجب جديد'),
      ),
    );
  }
}

class _HomeworkForm extends StatefulWidget {
  const _HomeworkForm();

  @override
  State<_HomeworkForm> createState() => _HomeworkFormState();
}

class _HomeworkFormState extends State<_HomeworkForm> {
  final _classId = TextEditingController();
  final _sectionId = TextEditingController();
  final _subjectId = TextEditingController();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _due = TextEditingController();

  @override
  void dispose() {
    _classId.dispose();
    _sectionId.dispose();
    _subjectId.dispose();
    _title.dispose();
    _description.dispose();
    _due.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          Text('واجب جديد', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _classId,
            decoration: const InputDecoration(labelText: 'رقم المرحلة'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _sectionId,
            decoration: const InputDecoration(labelText: 'رقم الفصل'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _subjectId,
            decoration: const InputDecoration(labelText: 'رقم المادة'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'العنوان'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _description,
            decoration: const InputDecoration(labelText: 'الوصف'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _due,
            decoration: const InputDecoration(
              labelText: 'تاريخ التسليم YYYY-MM-DD',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop({
                'class_id': int.tryParse(_classId.text) ?? 0,
                'section_id': int.tryParse(_sectionId.text) ?? 0,
                'subject_id': int.tryParse(_subjectId.text) ?? 0,
                'title': _title.text.trim(),
                'description': _description.text.trim(),
                'due': _due.text.trim(),
              });
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}
