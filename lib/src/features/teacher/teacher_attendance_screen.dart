import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class TeacherAttendanceScreen extends StatefulWidget {
  const TeacherAttendanceScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen> {
  late Future<Map<String, dynamic>> _assignmentsFuture;
  Map? _assignment;
  var _students = <Map<String, dynamic>>[];
  var _loadingRegister = false;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _assignmentsFuture = widget.apiClient.getMap('teacher/assignments');
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadRegister(Map assignment) async {
    setState(() {
      _assignment = assignment;
      _loadingRegister = true;
    });
    final data = await widget.apiClient.getMap(
      'teacher/attendance',
      queryParameters: {
        'class_id': assignment['class_id'],
        'section_id': assignment['section_id'],
        'date': _today,
      },
    );
    setState(() {
      _students = (data['students'] as List? ?? const [])
          .cast<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      _loadingRegister = false;
    });
  }

  Future<void> _save() async {
    final assignment = _assignment;
    if (assignment == null || _saving) {
      return;
    }
    setState(() => _saving = true);
    await widget.apiClient.putMap(
      'teacher/attendance',
      data: {
        'class_id': assignment['class_id'],
        'section_id': assignment['section_id'],
        'date': _today,
        'entries': [
          for (final student in _students)
            {
              'student_id': student['student_id'],
              'status': student['status'],
              'notes': student['notes'] ?? '',
            },
        ],
      },
    );
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم حفظ الحضور')));
    }
  }

  void _cycleStatus(Map<String, dynamic> student) {
    const statuses = ['present', 'absent', 'late'];
    final current = statuses.indexOf(
      student['status']?.toString() ?? 'present',
    );
    student['status'] = statuses[(current + 1) % statuses.length];
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _assignmentsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final assignments =
            (snapshot.data?['assignments'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('اختر الفصل', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (assignments.isEmpty) const DetailCard(title: 'لا توجد فصول'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final assignment in assignments.cast<Map>())
                  ChoiceChip(
                    label: Text(
                      '${assignment['class_name']} - ${assignment['section_name']}',
                    ),
                    selected:
                        _assignment?['class_id'] == assignment['class_id'] &&
                        _assignment?['section_id'] == assignment['section_id'],
                    onSelected: (_) => _loadRegister(assignment),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (_loadingRegister)
              const Center(child: CircularProgressIndicator()),
            for (final student in _students)
              Card(
                child: ListTile(
                  title: Text(student['name']?.toString() ?? ''),
                  subtitle: Text(_statusLabel(student['status']?.toString())),
                  trailing: const Icon(Icons.touch_app_outlined),
                  onTap: () => _cycleStatus(student),
                ),
              ),
            if (_students.isNotEmpty)
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'جار الحفظ...' : 'حفظ الحضور'),
              ),
          ],
        );
      },
    );
  }

  String _statusLabel(String? status) {
    return switch (status) {
      'absent' => 'غائب',
      'late' => 'متأخر',
      _ => 'حاضر',
    };
  }
}
