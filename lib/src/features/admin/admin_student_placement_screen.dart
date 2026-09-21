import 'package:flutter/material.dart';

import '../../core/api_client.dart';

enum AdminPlacementKind { move, promote }

class AdminStudentPlacementScreen extends StatefulWidget {
  const AdminStudentPlacementScreen({
    required this.apiClient,
    required this.student,
    required this.kind,
    super.key,
  });

  final ApiClient apiClient;
  final Map<String, dynamic> student;
  final AdminPlacementKind kind;

  @override
  State<AdminStudentPlacementScreen> createState() =>
      _AdminStudentPlacementScreenState();
}

class _AdminStudentPlacementScreenState
    extends State<AdminStudentPlacementScreen> {
  late Future<List<Map<String, dynamic>>> _classesFuture;
  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  late int? _classId;
  int? _sectionId;
  bool _busy = false;

  bool get _promoting => widget.kind == AdminPlacementKind.promote;

  int _currentClassId() {
    final klass = widget.student['class'];
    if (klass is Map && klass['id'] is num) {
      return (klass['id'] as num).toInt();
    }
    return 0;
  }

  int _currentSectionId() {
    final section = widget.student['section'];
    if (section is Map && section['id'] is num) {
      return (section['id'] as num).toInt();
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _classId = _currentClassId();
    _sectionId = _currentSectionId();
    _classesFuture = _loadClasses();
  }

  Future<List<Map<String, dynamic>>> _loadClasses() async {
    final data = await widget.apiClient.getMap('admin/classes');
    final classes = (data['classes'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    for (final c in classes) {
      if ((c['id'] as num).toInt() == _currentClassId()) {
        _classId = _currentClassId();
      }
    }
    return classes;
  }

  Future<void> _loadSections(int classId) async {
    final data = await widget.apiClient.getMap(
      'admin/sections',
      queryParameters: {'class_id': '$classId'},
    );
    setState(() {
      _sections = (data['sections'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
    });
  }

  Future<void> _save() async {
    if (_classId == null) {
      _showSnack('اختر الصف.');
      return;
    }
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'class_id': _classId!,
        'section_id': _sectionId ?? 0,
      };
      final response = _promoting
          ? await widget.apiClient.postMap(
              'admin/students/${widget.student['id']}/promote',
              data: body,
            )
          : await widget.apiClient.putMap(
              'admin/students/${widget.student['id']}/section',
              data: body,
            );
      _showSnack(
        _promoting
            ? 'تم نقل الطالب إلى العام ${response['year']}.'
            : 'تم نقل الطالب بنجاح.',
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on Exception catch (error) {
      _showSnack(
        error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'حدث خطأ غير متوقع.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_promoting ? 'الترقية للعام القادم' : 'نقل الطالب'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _classesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          _classes = snapshot.data ?? const [];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${widget.student['name'] ?? ''}${_promoting ? '' : ' — '}'
                '${_promoting ? ' سيُسجَّل في العام الدراسي القادم.' : ''}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<int?>(
                initialValue: _classId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الصف'),
                items: [
                  for (final c in _classes)
                    DropdownMenuItem<int?>(
                      value: (c['id'] as num).toInt(),
                      child: Text(c['name']?.toString() ?? ''),
                    ),
                ],
                onChanged: (value) {
                  setState(() {
                    _classId = value;
                    _sectionId = null;
                  });
                  if (value != null) {
                    _loadSections(value);
                  }
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int?>(
                initialValue: _sectionId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الفصل (اختياري)'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('بدون فصل'),
                  ),
                  for (final s in _sections)
                    DropdownMenuItem<int?>(
                      value: (s['id'] as num).toInt(),
                      child: Text(s['name']?.toString() ?? ''),
                    ),
                ],
                onChanged: (value) => setState(() => _sectionId = value),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('حفظ'),
              ),
            ],
          );
        },
      ),
    );
  }
}
