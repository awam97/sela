import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  var _mode = 0; // 0 = daily register, 1 = month report

  List<Map<String, dynamic>> _classes = const [];
  List<Map<String, dynamic>> _sections = const [];
  int? _classId;
  int? _sectionId;
  bool _pickupsLoading = true;

  var _students = <Map<String, dynamic>>[];
  var _reportStudents = <Map<String, dynamic>>[];
  var _reportMonth = '';
  var _reportYear = '';
  var _loading = false;
  var _saving = false;

  DateTime _date = DateTime.now();
  DateTime _month = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadPickups();
  }

  String get _dateString {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String get _monthString {
    final d = _month;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}';
  }

  Future<void> _loadPickups() async {
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      await _loadSections();
      if (mounted) {
        setState(() {
          _classes = (data['classes'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _pickupsLoading = false;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _pickupsLoading = false);
      }
    }
  }

  Future<void> _loadSections() async {
    final classId = _classId;
    _sections = const [];
    if (classId == null) {
      return;
    }
    final data = await widget.apiClient.getMap(
      'admin/sections',
      queryParameters: {'class_id': '$classId'},
    );
    if (mounted) {
      setState(() {
        _sections = (data['sections'] as List? ?? const [])
            .cast<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      });
    }
  }

  bool get _targetReady => _classId != null && _sectionId != null;

  Future<void> _loadRegister() async {
    if (!_targetReady) {
      return;
    }
    setState(() {
      _loading = true;
      _students = const [];
    });
    try {
      final data = await widget.apiClient.getMap(
        'admin/attendance',
        queryParameters: {
          'class_id': '$_classId',
          'section_id': '$_sectionId',
          'date': _dateString,
        },
      );
      if (mounted) {
        setState(() {
          _students = (data['students'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loading = false;
        });
      }
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadReport() async {
    if (!_targetReady) {
      return;
    }
    setState(() {
      _loading = true;
      _reportStudents = const [];
    });
    try {
      final data = await widget.apiClient.getMap(
        'admin/attendance/report',
        queryParameters: {
          'class_id': '$_classId',
          'section_id': '$_sectionId',
          'month': _monthString,
        },
      );
      if (mounted) {
        setState(() {
          _reportYear = data['year']?.toString() ?? '';
          _reportMonth = data['month']?.toString() ?? '';
          _reportStudents = (data['students'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loading = false;
        });
      }
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    if (!_targetReady || _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.apiClient.putMap(
        'admin/attendance',
        data: {
          'class_id': _classId,
          'section_id': _sectionId,
          'date': _dateString,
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حفظ الحضور')));
      }
    } on Exception catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 366 * 2)),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _loadRegister();
    }
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_month.year, _month.month, 1),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _month = DateTime(picked.year, picked.month, 1));
      _loadReport();
    }
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error is ApiException && error.apiMessage.isNotEmpty
              ? error.apiMessage
              : 'حدث خطأ غير متوقع.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الحضور')),
      body: _pickupsLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      label: Text('سجل اليوم'),
                      icon: Icon(Icons.event_note_outlined),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('تقرير الشهر'),
                      icon: Icon(Icons.calendar_month_outlined),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (selection) {
                    setState(() => _mode = selection.first);
                  },
                ),
                const SizedBox(height: 20),
                _buildClassSectionPickers(),
                if (_mode == 0) ...[
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text(_dateString),
                    trailing: const Text('تغيير اليوم'),
                    onTap: _pickDate,
                  ),
                ] else ...[
                  const SizedBox(height: 14),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: Text(_monthString),
                    trailing: const Text('تغيير الشهر'),
                    onTap: _pickMonth,
                  ),
                ],
                const SizedBox(height: 10),
                if (_mode == 0) _buildRegisterBody() else _buildReportBody(),
              ],
            ),
    );
  }

  Widget _buildClassSectionPickers() {
    return Column(
      children: [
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
          onChanged: (value) async {
            setState(() {
              _classId = value;
              _sectionId = null;
            });
            await _loadSections();
            if (_targetReady && _mode == 0) {
              _loadRegister();
            }
            if (_targetReady && _mode == 1) {
              _loadReport();
            }
          },
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<int?>(
          initialValue: _sectionId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'الفصل'),
          items: [
            for (final s in _sections)
              DropdownMenuItem<int?>(
                value: (s['id'] as num).toInt(),
                child: Text(s['name']?.toString() ?? ''),
              ),
          ],
          onChanged: (value) {
            setState(() => _sectionId = value);
            if (_targetReady && _mode == 0) {
              _loadRegister();
            }
            if (_targetReady && _mode == 1) {
              _loadReport();
            }
          },
        ),
      ],
    );
  }

  Widget _buildRegisterBody() {
    if (!_targetReady) {
      return const DetailCard(title: 'اختر الصف والفصل لعرض سجل الحضور.');
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      children: [
        for (final student in _students)
          Card(
            child: ListTile(
              title: Text(student['name']?.toString() ?? ''),
              subtitle: Text(_statusLabel(student['status']?.toString())),
              trailing: const Icon(Icons.touch_app_outlined),
              onTap: () => _cycleStatus(student),
            ),
          ),
        if (_students.isEmpty)
          const DetailCard(title: 'لا يوجد طلاب في هذا الفصل.'),
        if (_students.isNotEmpty)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'جار الحفظ...' : 'حفظ الحضور'),
          ),
      ],
    );
  }

  Widget _buildReportBody() {
    if (!_targetReady) {
      return const DetailCard(title: 'اختر الصف والفصل لعرض التقرير.');
    }
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_reportStudents.isEmpty) {
      return const DetailCard(title: 'لا يوجد سجل حضور لهذا الشهر.');
    }
    return Column(
      children: [
        DetailCard(
          title: 'تقرير شهر $_reportMonth',
          subtitle: 'العام $_reportYear',
        ),
        const SizedBox(height: 8),
        for (final student in _reportStudents)
          _StudentReportCard(data: student),
      ],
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

class _StudentReportCard extends StatelessWidget {
  const _StudentReportCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final present = (data['present'] as num?)?.toInt() ?? 0;
    final absent = (data['absent'] as num?)?.toInt() ?? 0;
    final late = (data['late'] as num?)?.toInt() ?? 0;
    final days = (data['days'] as List? ?? const []);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['name']?.toString() ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                _countChip(context, 'حاضر', present.toString(), Colors.green),
                _countChip(context, 'غائب', absent.toString(), Colors.red),
                _countChip(context, 'متأخر', late.toString(), Colors.amber),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final day in days.cast<Map>())
                  _DayDot(
                    status: day['status']?.toString() ?? 'present',
                    day: day['day'],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _countChip(
    BuildContext context,
    String label,
    String count,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.status, required this.day});

  final String status;
  final dynamic day;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'absent' => Colors.red,
      'late' => Colors.amber,
      _ => Colors.green,
    };
    return Tooltip(
      message:
          '${day ?? ''} - ${switch (status) {
            'absent' => 'غائب',
            'late' => 'متأخر',
            _ => 'حاضر',
          }}',
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color),
        ),
        child: Text('$day', style: TextStyle(color: color, fontSize: 12)),
      ),
    );
  }
}
