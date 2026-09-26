import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import '../shared/user_avatar.dart';
import 'admin_student_edit_screen.dart';
import 'admin_student_placement_screen.dart';

class AdminStudentDetailScreen extends StatefulWidget {
  const AdminStudentDetailScreen({
    required this.apiClient,
    required this.studentId,
    super.key,
  });

  final ApiClient apiClient;
  final int studentId;

  @override
  State<AdminStudentDetailScreen> createState() =>
      _AdminStudentDetailScreenState();
}

class _AdminStudentDetailScreenState extends State<AdminStudentDetailScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() {
    return widget.apiClient.getMap('admin/students/${widget.studentId}');
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Map<String, dynamic>? _studentOf(Map<String, dynamic> data) {
    final student = data['student'];
    if (student is Map<String, dynamic>) {
      return student;
    }
    if (student is Map) {
      return Map<String, dynamic>.from(student);
    }
    return null;
  }

  Future<void> _openEdit(Map<String, dynamic> student) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminStudentEditScreen(
          apiClient: widget.apiClient,
          student: student,
        ),
      ),
    );
    _reload();
  }

  Future<void> _openPlacement(
    Map<String, dynamic> student,
    AdminPlacementKind kind,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminStudentPlacementScreen(
          apiClient: widget.apiClient,
          student: student,
          kind: kind,
        ),
      ),
    );
    _reload();
  }

  Future<void> _setActive(Map<String, dynamic> student, bool active) async {
    try {
      await widget.apiClient.postMap(
        'admin/students/${student['id']}/${active ? 'activate' : 'deactivate'}',
      );
      _showSnack('تم ${active ? 'تفعيل' : 'سحب'} الطالب.');
      _reload();
    } on Exception catch (error) {
      _showSnack(_messageOf(error));
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _messageOf(Object error) {
    if (error is ApiException && error.apiMessage.isNotEmpty) {
      return error.apiMessage;
    }
    return 'حدث خطأ غير متوقع.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بيانات الطالب')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('تعذر تحميل البيانات.'),
                ),
              ),
            );
          }
          final student = _studentOf(snapshot.data ?? const {});
          if (student == null) {
            return const Center(
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('الطالب غير موجود.'),
                ),
              ),
            );
          }
          return _buildContent(student);
        },
      ),
    );
  }

  Widget _buildContent(Map<String, dynamic> student) {
    final active = student['active'] == true;
    final klass = student['class'] is Map ? student['class'] as Map : const {};
    final section = student['section'] is Map
        ? student['section'] as Map
        : const {};
    final id = (student['id'] as num?)?.toInt() ?? 0;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: UserAvatar(
              name: student['name']?.toString() ?? '',
              photoUrl: student['photo_url']?.toString(),
              radius: 44,
            ),
          ),
        ),
        DetailCard(
          title: student['name']?.toString() ?? '',
          subtitle:
              'الصف: ${klass['name'] ?? ''} — الفصل: ${section['name'] ?? ''}',
          trailing: active ? 'مفعل' : 'منسحب',
          children: [
            const Divider(height: 20),
            _InfoRow(
              label: 'رقم القيد',
              value: student['roll']?.toString() ?? '',
            ),
            _InfoRow(
              label: 'الجنس',
              value: student['gender'] == 'female' ? 'أنثى' : 'ذكر',
            ),
            _InfoRow(
              label: 'رقم الهاتف',
              value: student['phone']?.toString() ?? '',
            ),
            _InfoRow(
              label: 'اسم الأم',
              value: student['mother']?.toString() ?? '',
            ),
            _InfoRow(
              label: 'الرقم الوطني',
              value: student['nationalid']?.toString() ?? '',
            ),
          ],
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('تعديل البيانات'),
                onTap: () => _openEdit(student),
              ),
              ListTile(
                leading: const Icon(Icons.sync_alt),
                title: const Text('نقل إلى فصل/قسم'),
                onTap: () => _openPlacement(student, AdminPlacementKind.move),
              ),
              ListTile(
                leading: const Icon(Icons.trending_up),
                title: const Text('ترقية للعام الدراسي القادم'),
                onTap: () =>
                    _openPlacement(student, AdminPlacementKind.promote),
              ),
              ListTile(
                leading: Icon(
                  active ? Icons.person_off_outlined : Icons.person_add_alt,
                  color: active
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
                title: Text(active ? 'سحب الطالب' : 'إعادة تفعيل الطالب'),
                onTap: () => _setActive(student, !active),
              ),
            ],
          ),
        ),
        if (id > 0)
          Align(
            child: TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('رجوع'),
            ),
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
