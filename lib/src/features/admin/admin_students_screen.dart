import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/app_strings.dart';
import '../shared/detail_card.dart';
import '../shared/user_avatar.dart';
import 'admin_student_detail_screen.dart';
import 'admin_student_edit_screen.dart';

class AdminStudentsScreen extends StatefulWidget {
  const AdminStudentsScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminStudentsScreen> createState() => _AdminStudentsScreenState();
}

class _AdminStudentsScreenState extends State<AdminStudentsScreen> {
  final _search = TextEditingController();
  late Future<Map<String, dynamic>> _future;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  int? _classId;
  int? _sectionId;
  String? _active;
  var _filtersExpanded = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final classes = await widget.apiClient.getMap('admin/classes');
    _classes = (classes['classes'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    if (_classId == null) {
      _sections = const [];
    } else {
      final sections = await widget.apiClient.getMap(
        'admin/sections',
        queryParameters: {'class_id': '$_classId'},
      );
      _sections = (sections['sections'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
    }
    final query = <String, dynamic>{};
    final q = _search.text.trim();
    if (q.isNotEmpty) {
      query['q'] = q;
    }
    if (_classId != null) {
      query['class_id'] = '$_classId';
    }
    if (_sectionId != null) {
      query['section_id'] = '$_sectionId';
    }
    if (_active != null) {
      query['active'] = _active!;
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

  void _onClassChanged(int? classId) {
    _classId = classId;
    _sectionId = null;
    _reload();
  }

  Future<void> _openDetail(Map<String, dynamic> student) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminStudentDetailScreen(
          apiClient: widget.apiClient,
          studentId: (student['id'] as num).toInt(),
        ),
      ),
    );
    _reload();
  }

  Future<void> _openEditor() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AdminStudentEditScreen(apiClient: widget.apiClient),
      ),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.students)),
      floatingActionButton: FloatingActionButton(
        onPressed: _openEditor,
        tooltip: 'إضافة طالب',
        child: const Icon(Icons.person_add),
      ),
      body: Column(
        children: [
          _buildFilters(context),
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
                        .cast<Map<String, dynamic>>();
                return RefreshIndicator(
                  onRefresh: _reloadAsync,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (students.isEmpty)
                        const DetailCard(title: 'لا يوجد طلاب'),
                      for (final student in students)
                        _StudentTile(
                          student: student,
                          onTap: () => _openDetail(student),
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

  Widget _buildFilters(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Card(
        child: ExpansionTile(
          initiallyExpanded: _filtersExpanded,
          onExpansionChanged: (value) =>
              setState(() => _filtersExpanded = value),
          leading: const Icon(Icons.tune_outlined),
          title: const Text('الفلاتر والبحث'),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'بحث بالاسم أو رقم القيد...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: _reload,
                  tooltip: 'بحث',
                ),
              ),
              onSubmitted: (_) => _reload(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _classDropdown()),
                const SizedBox(width: 8),
                Expanded(child: _sectionDropdown()),
              ],
            ),
            const SizedBox(height: 8),
            Row(children: [Expanded(child: _activeDropdown())]),
          ],
        ),
      ),
    );
  }

  Widget _classDropdown() {
    return DropdownButtonFormField<int?>(
      initialValue: _classId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'المرحلة الدراسية',
        isDense: true,
      ),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('كل المراحل')),
        for (final c in _classes)
          DropdownMenuItem<int?>(
            value: (c['id'] as num).toInt(),
            child: Text(c['name']?.toString() ?? ''),
          ),
      ],
      onChanged: (value) => _onClassChanged(value),
    );
  }

  Widget _sectionDropdown() {
    return DropdownButtonFormField<int?>(
      initialValue: _sectionId,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'الفصل', isDense: true),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('كل الفصول')),
        for (final s in _sections)
          DropdownMenuItem<int?>(
            value: (s['id'] as num).toInt(),
            child: Text(s['name']?.toString() ?? ''),
          ),
      ],
      onChanged: (value) {
        setState(() {
          _sectionId = value;
        });
        _reload();
      },
    );
  }

  Widget _activeDropdown() {
    return DropdownButtonFormField<String?>(
      initialValue: _active,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'الحالة', isDense: true),
      items: const [
        DropdownMenuItem<String?>(value: null, child: Text('الكل')),
        DropdownMenuItem<String?>(value: '1', child: Text('المفعّلون')),
        DropdownMenuItem<String?>(value: '0', child: Text('المنسحبون')),
      ],
      onChanged: (value) {
        setState(() {
          _active = value;
        });
        _reload();
      },
    );
  }
}

class _StudentTile extends StatelessWidget {
  const _StudentTile({required this.student, required this.onTap});

  final Map<String, dynamic> student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = student['active'] == true;
    final klass = student['class'] is Map ? student['class'] as Map : const {};
    final section = student['section'] is Map
        ? student['section'] as Map
        : const {};
    final placement = '${klass['name'] ?? ''} · ${section['name'] ?? ''}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: UserAvatar(
          name: student['name']?.toString() ?? '',
          photoUrl: student['photo_url']?.toString(),
        ),
        title: Text(student['name']?.toString() ?? ''),
        subtitle: Text(placement.trim()),
        trailing: Text(
          active ? 'مفعل' : 'منسحب',
          style: TextStyle(
            color: active
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.error,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
