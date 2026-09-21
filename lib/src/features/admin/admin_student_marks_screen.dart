import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';
import '../student/student_marks_screen.dart';

class AdminStudentMarksScreen extends StatefulWidget {
  const AdminStudentMarksScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminStudentMarksScreen> createState() =>
      _AdminStudentMarksScreenState();
}

class _AdminStudentMarksScreenState extends State<AdminStudentMarksScreen> {
  final _search = TextEditingController();
  late Future<Map<String, dynamic>> _future;
  List<Map<String, dynamic>> _classes = const [];
  int? _classId;

  @override
  void initState() {
    super.initState();
    _loadClasses();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      if (mounted) {
        setState(() {
          _classes = (data['classes'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        });
      }
    } on Exception {
      // The student list reports picker errors.
    }
  }

  Future<Map<String, dynamic>> _load() async {
    final query = <String, dynamic>{};
    final q = _search.text.trim();
    if (q.isNotEmpty) {
      query['q'] = q;
    }
    if (_classId != null) {
      query['class_id'] = '$_classId';
    }
    return widget.apiClient.getMap(
      'admin/students',
      queryParameters: query.isEmpty ? null : query,
    );
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _reloadAsync() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _openMarks(Map<String, dynamic> student) async {
    final id = (student['id'] as num?)?.toInt() ?? 0;
    if (id <= 0) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminStudentReportCardScreen(
          apiClient: widget.apiClient,
          studentId: id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درجات الطالب')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Column(
              children: [
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'بحث بالاسم أو رقم القيد...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: _reload,
                      tooltip: 'بحث',
                    ),
                  ),
                  onSubmitted: (_) => _reload(),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  initialValue: _classId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'الصف',
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('كل الصفوف'),
                    ),
                    for (final c in _classes)
                      DropdownMenuItem<int?>(
                        value: (c['id'] as num).toInt(),
                        child: Text(c['name']?.toString() ?? ''),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _classId = value);
                    _reload();
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return RefreshIndicator(
                    onRefresh: _reloadAsync,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: const [
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(18),
                            child: Text('تعذر تحميل البيانات.'),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                final students =
                    (snapshot.data?['students'] as List? ?? const [])
                        .cast<Map>()
                        .map((item) => Map<String, dynamic>.from(item))
                        .toList();
                return RefreshIndicator(
                  onRefresh: _reloadAsync,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (students.isEmpty)
                        const DetailCard(title: 'لا يوجد طلاب.'),
                      for (final student in students)
                        _StudentMarksTile(
                          student: student,
                          onTap: () => _openMarks(student),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AdminStudentReportCardScreen extends StatelessWidget {
  const AdminStudentReportCardScreen({
    required this.apiClient,
    required this.studentId,
    super.key,
  });

  final ApiClient apiClient;
  final int studentId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('درجات الطالب')),
      body: StudentMarksScreen(
        apiClient: apiClient,
        loader: () => apiClient.getMap('admin/students/$studentId/marks'),
      ),
    );
  }
}

class _StudentMarksTile extends StatelessWidget {
  const _StudentMarksTile({required this.student, required this.onTap});

  final Map<String, dynamic> student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final klass = student['class'] is Map ? student['class'] as Map : const {};
    final section = student['section'] is Map
        ? student['section'] as Map
        : const {};
    final placement = '${klass['name'] ?? ''} · ${section['name'] ?? ''}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person)),
        title: Text(student['name']?.toString() ?? ''),
        subtitle: Text(placement.trim()),
        trailing: const Icon(Icons.grading_outlined),
        onTap: onTap,
      ),
    );
  }
}
