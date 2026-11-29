import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' as intl;
import '../services/api_service.dart';
import '../widgets/sela_ui.dart';
import '../services/app_titles.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({Key? key}) : super(key: key);

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<dynamic> _students = [];
  List<dynamic> _classes = [];
  
  int? _selectedClassId;
  DateTime _selectedDate = DateTime.now();
  
  // Maps student_id to attendance status (1 = present, 2 = absent, 3 = late)
  final Map<int, int> _attendanceRecords = {};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchRosterData();
  }

  Future<void> _fetchRosterData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getStudents();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['status'] == 'success') {
          _classes = result['classes'];
          _students = result['students'];
          
          if (_classes.isNotEmpty) {
            _selectedClassId = int.tryParse(_classes.first['class_id'].toString());
            _initializeRoster();
          }
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  void _initializeRoster() {
    _attendanceRecords.clear();
    if (_selectedClassId == null) return;
    
    // Filter active students belonging to the selected class
    final classStudents = _students.where((s) =>
        s['class_id'] != null && int.tryParse(s['class_id'].toString()) == _selectedClassId
    );

    for (var student in classStudents) {
      final studentId = int.tryParse(student['student_id'].toString());
      if (studentId != null) {
        // Defaulting status to 1 (Present) for faster workflow
        _attendanceRecords[studentId] = 1;
      }
    }
  }

  void _handleSaveAttendance() async {
    if (_selectedClassId == null || _attendanceRecords.isEmpty) return;

    setState(() {
      _isSaving = true;
    });

    final dateStr = intl.DateFormat('yyyy-MM-dd').format(_selectedDate);
    final result = await ApiService.saveAttendance(
      _selectedClassId!,
      dateStr,
      _attendanceRecords,
    );

    if (mounted) {
      setState(() {
        _isSaving = false;
      });

      if (result['status'] == 'success') {
        // Show success sheet in Arabic
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppTitles.lblSuccessSave,
              style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('تنبيه خطأ', style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold, color: Colors.red)),
            content: Text(result['message'] ?? 'فشلت عملية حفظ التحضير', style: GoogleFonts.ibmPlexSansArabic()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('حسناً', style: GoogleFonts.ibmPlexSansArabic()),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime.now(),
      locale: const Locale('ar', 'AE'),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final classStudents = _students
        .where((s) =>
            _selectedClassId != null &&
            s['class_id'] != null &&
            int.tryParse(s['class_id'].toString()) == _selectedClassId)
        .toList();
    final className = _classes
        .where((c) => int.tryParse(c['class_id'].toString()) == _selectedClassId)
        .map((c) => (c['name'] ?? '').toString())
        .firstWhere((_) => true, orElse: () => '');
    final present = _attendanceRecords.values.where((v) => v == 1).length;
    final dateLabel = intl.DateFormat('EEEE d MMMM', 'ar').format(_selectedDate);

    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  SelaSquareButton(
                      icon: Icons.chevron_left_rounded, tooltip: 'رجوع', onTap: () => Navigator.maybePop(context)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تسجيل الحضور', style: selaText(18, weight: FontWeight.w700)),
                        Text([className, dateLabel].where((e) => e.isNotEmpty).join(' — '),
                            style: selaText(12, color: SelaColors.muted)),
                      ],
                    ),
                  ),
                  SelaSquareButton(icon: Icons.calendar_month_outlined, tooltip: 'تغيير التاريخ', onTap: _pickDate),
                ],
              ),
            ),
            if (!_isLoading && _classes.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _classes.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final id = int.tryParse(_classes[i]['class_id'].toString());
                    return SelaChip(
                      (_classes[i]['name'] ?? '').toString(),
                      selected: id == _selectedClassId,
                      onTap: () => setState(() {
                        _selectedClassId = id;
                        _initializeRoster();
                      }),
                    );
                  },
                ),
              ),
            ],
            if (!_isLoading && classStudents.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '$present', style: selaText(14, weight: FontWeight.w700)),
                        TextSpan(
                            text: ' من ${classStudents.length} حاضرون', style: selaText(14, color: SelaColors.muted)),
                      ])),
                    ),
                    TextButton(
                      onPressed: () => setState(_initializeRoster),
                      child: Text('تحديد الكل حاضر',
                          style: selaText(13, weight: FontWeight.w700, color: SelaColors.primary)),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _isLoading || _errorMessage != null || classStudents.isEmpty
                  ? SelaStatus(
                      loading: _isLoading,
                      error: _errorMessage,
                      onRetry: _fetchRosterData,
                      emptyText: 'لا يوجد طلاب مسجّلون في هذا الصف.',
                      emptyIcon: Icons.people_outline_rounded,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      itemCount: classStudents.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final student = classStudents[index];
                        final studentId = int.tryParse(student['student_id'].toString()) ?? 0;
                        final status = _attendanceRecords[studentId] ?? 1;
                        final name = (student['name'] ?? '').toString();
                        return SelaCard(
                          radius: 18,
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  SelaAvatar(name, size: 32),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(name, style: selaText(15, weight: FontWeight.w700))),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                    color: const Color(0xffE6EFED), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  children: [
                                    _buildStateButton(studentId, 1, 'حاضر', SelaColors.primary, Colors.white, status == 1),
                                    _buildStateButton(studentId, 2, 'غائب', SelaColors.badFg, Colors.white, status == 2),
                                    _buildStateButton(studentId, 3, 'متأخر', SelaColors.gold, SelaColors.ink, status == 3),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _selectedClassId == null || classStudents.isEmpty
          ? null
          : SelaBottomBar(label: 'حفظ سجل الحضور', busy: _isSaving, onPressed: _handleSaveAttendance),
    );
  }

  Widget _buildStateButton(int studentId, int targetStatus, String label, Color bg, Color fg, bool isSelected) {
    return Expanded(
      child: Semantics(
        selected: isSelected,
        button: true,
        child: InkWell(
          onTap: () => setState(() => _attendanceRecords[studentId] = targetStatus),
          borderRadius: BorderRadius.circular(9),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? bg : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              style: selaText(13,
                  weight: isSelected ? FontWeight.w700 : FontWeight.w600, color: isSelected ? fg : SelaColors.muted),
            ),
          ),
        ),
      ),
    );
  }
}
