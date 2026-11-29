import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../services/app_titles.dart';
import '../widgets/sela_ui.dart';
import 'student_profile_screen.dart';

class StudentsScreen extends StatefulWidget {
  /// True when shown as a tab of the home screen (no back button).
  final bool embedded;

  /// Opens the "new student" form as soon as the list has loaded.
  final bool openAddForm;
  const StudentsScreen({super.key, this.embedded = false, this.openAddForm = false});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  bool _isLoading = true;
  List<dynamic> _students = [];
  List<dynamic> _classes = [];
  List<dynamic> _filteredStudents = [];
  
  String _searchQuery = '';
  int? _selectedClassId; // null represents "All"
  String? _errorMessage;
  bool _addFormShown = false;

  @override
  void initState() {
    super.initState();
    _fetchStudentsData();
  }

  Future<void> _fetchStudentsData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getStudents();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['status'] == 'success') {
          _students = result['students'];
          _classes = result['classes'];
          _applyFilters();
        } else {
          _errorMessage = result['message'];
        }
      });
      if (widget.openAddForm && !_addFormShown && _errorMessage == null) {
        _addFormShown = true;
        _showStudentForm(null);
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredStudents = _students.where((student) {
        // 1. Search Query Filter (name or phone)
        final name = (student['name'] ?? '').toString().toLowerCase();
        final phone = (student['phone'] ?? '').toString();
        final matchesSearch = name.contains(_searchQuery.toLowerCase()) || phone.contains(_searchQuery);

        // 2. Categorical Class Filter
        final matchesClass = _selectedClassId == null || 
            (student['class_id'] != null && int.tryParse(student['class_id'].toString()) == _selectedClassId);

        return matchesSearch && matchesClass;
      }).toList();
    });
  }

  void _showStudentForm(dynamic student) {
    final bool isEdit = student != null;
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    
    final TextEditingController nameController = TextEditingController(
      text: isEdit ? (student['name'] ?? '') : ''
    );
    final TextEditingController phoneController = TextEditingController(
      text: isEdit ? (student['phone'] ?? '') : ''
    );
    // The live site also asks for the mother's name, and a first password for a new student.
    final TextEditingController motherController = TextEditingController();
    final TextEditingController passwordController = TextEditingController();
    
    String selectedSex = isEdit ? (student['sex'] ?? 'male') : 'male';
    int? selectedClassId = isEdit 
        ? int.tryParse(student['class_id'].toString()) 
        : (_classes.isNotEmpty ? int.tryParse(_classes[0]['class_id'].toString()) : null);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              padding: EdgeInsets.only(
                top: 24,
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Center(
                        child: Container(
                          width: 48,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isEdit ? 'تعديل بيانات الطالب' : 'إضافة طالب جديد للمؤسسة',
                        style: GoogleFonts.ibmPlexSansArabic(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xff0F5161),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Text(
                        'اسم الطالب الكامل',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: nameController,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        decoration: InputDecoration(
                          hintText: 'أدخل الاسم رباعياً...',
                          hintStyle: GoogleFonts.ibmPlexSansArabic(color: Colors.grey.shade400, fontSize: 13),
                          prefixIcon: const Icon(Icons.person_rounded, color: Color(0xff0F5161)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'الاسم مطلوب للتحقق';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      Text(
                        'رقم الهاتف للمتابعة',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          hintText: '09xxxxxxxx',
                          hintStyle: GoogleFonts.ibmPlexSansArabic(color: Colors.grey.shade400, fontSize: 13),
                          prefixIcon: const Icon(Icons.phone_iphone_rounded, color: Color(0xff0F5161)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (!isEdit) ...[
                      Text(
                        'اسم الأم',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: motherController,
                        textAlign: TextAlign.right,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'أدخل اسم الأم' : null,
                        decoration: InputDecoration(
                          hintText: 'اسم الأم الثلاثي',
                          hintStyle: GoogleFonts.ibmPlexSansArabic(color: Colors.grey.shade400, fontSize: 13),
                          prefixIcon: const Icon(Icons.family_restroom_rounded, color: Color(0xff0F5161)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'كلمة مرور الطالب',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: passwordController,
                        textAlign: TextAlign.right,
                        obscureText: true,
                        validator: (v) => (v == null || v.length < 4) ? 'كلمة المرور 4 أحرف على الأقل' : null,
                        decoration: InputDecoration(
                          hintText: '4 أحرف على الأقل',
                          hintStyle: GoogleFonts.ibmPlexSansArabic(color: Colors.grey.shade400, fontSize: 13),
                          prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xff0F5161)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ],
                      Text(
                        'المرحلة والصف الدراسي',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<int>(
                        value: selectedClassId,
                        alignment: Alignment.centerRight,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          prefixIcon: const Icon(Icons.school_rounded, color: Color(0xff0F5161)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        items: _classes.map<DropdownMenuItem<int>>((item) {
                          return DropdownMenuItem<int>(
                            value: int.tryParse(item['class_id'].toString()),
                            alignment: Alignment.centerRight,
                            child: Text(
                              item['name'],
                              style: GoogleFonts.ibmPlexSansArabic(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          );
                        }).toList(),
                        onChanged: isEdit ? null : (val) {
                          setModalState(() {
                            selectedClassId = val;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      Text(
                        'جنس الطالب',
                        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          ChoiceChip(
                            label: Text('أنثى', style: GoogleFonts.ibmPlexSansArabic(fontSize: 12)),
                            selected: selectedSex == 'female',
                            selectedColor: Colors.pink.shade50,
                            labelStyle: GoogleFonts.ibmPlexSansArabic(
                              color: selectedSex == 'female' ? Colors.pink.shade700 : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  selectedSex = 'female';
                                });
                              }
                            },
                          ),
                          const SizedBox(width: 12),
                          ChoiceChip(
                            label: Text('ذكر', style: GoogleFonts.ibmPlexSansArabic(fontSize: 12)),
                            selected: selectedSex == 'male',
                            selectedColor: Colors.blue.shade50,
                            labelStyle: GoogleFonts.ibmPlexSansArabic(
                              color: selectedSex == 'male' ? Colors.blue.shade700 : Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setModalState(() {
                                  selectedSex = 'male';
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              if (selectedClassId == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'يرجى تحديد الصف الدراسي أولاً',
                                      style: GoogleFonts.ibmPlexSansArabic(),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                );
                                return;
                              }

                              Navigator.pop(context);

                              setState(() {
                                _isLoading = true;
                              });

                              Map<String, dynamic> response;
                              if (isEdit) {
                                final int studentId = int.parse(student['student_id'].toString());
                                response = await ApiService.editStudent(
                                  studentId,
                                  nameController.text.trim(),
                                  phoneController.text.trim(),
                                  selectedSex,
                                  selectedClassId!,
                                );
                              } else {
                                response = await ApiService.createStudent(
                                  nameController.text.trim(),
                                  phoneController.text.trim(),
                                  selectedSex,
                                  selectedClassId!,
                                  mother: motherController.text.trim(),
                                  password: passwordController.text,
                                );
                              }

                              if (response['status'] == 'success') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: Colors.green.shade700,
                                    content: Text(
                                      AppTitles.lblSuccessSave,
                                      style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                );
                                _fetchStudentsData();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: Colors.red.shade700,
                                    content: Text(
                                      response['message'] ?? 'فشل حفظ التعديلات',
                                      style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                );
                                setState(() {
                                  _isLoading = false;
                                });
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff0F5161),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            isEdit ? 'تحديث البيانات' : 'حفظ البيانات وإضافة',
                            style: GoogleFonts.ibmPlexSansArabic(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteStudent(dynamic student) {
    final int studentId = int.parse(student['student_id'].toString());
    final String name = student['name'] ?? '';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'تأكيد الحذف!',
            style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold, color: Colors.red.shade800),
            textAlign: TextAlign.right,
          ),
          content: Text(
            'هل أنت متأكد من حذف الطالب "$name" نهائياً؟ هذا الإجراء سيقوم بمسح كافة السجلات التابعة له ولا يمكن التراجع عنه.',
            style: GoogleFonts.ibmPlexSansArabic(fontSize: 13),
            textAlign: TextAlign.right,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'إلغاء',
                style: GoogleFonts.ibmPlexSansArabic(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                setState(() {
                  _isLoading = true;
                });

                final response = await ApiService.deleteStudent(studentId);

                if (response['status'] == 'success') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.green.shade700,
                      content: Text(
                        'تم حذف الطالب بنجاح',
                        style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  );
                  _fetchStudentsData();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red.shade700,
                      content: Text(
                        response['message'] ?? 'فشل حذف الطالب',
                        style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  );
                  setState(() {
                    _isLoading = false;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                'حذف نهائي',
                style: GoogleFonts.ibmPlexSansArabic(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (!widget.embedded) ...[
                SelaSquareButton(
                    icon: Icons.chevron_left_rounded, tooltip: 'رجوع', onTap: () => Navigator.maybePop(context)),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: SelaPageHeader(
                  'الطلاب',
                  subtitle: _isLoading ? null : '${_students.length} طالباً مسجّلاً',
                ),
              ),
              SelaSquareButton(
                icon: Icons.add_rounded,
                tooltip: 'إضافة طالب',
                filled: true,
                onTap: () => _showStudentForm(null),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (value) {
              _searchQuery = value;
              _applyFilters();
            },
            style: selaText(15),
            decoration: InputDecoration(
              hintText: 'ابحث بالاسم أو رقم الهاتف',
              hintStyle: selaText(15, color: const Color(0xff8B999B)),
              prefixIcon: const Icon(Icons.search_rounded, color: SelaColors.muted, size: 20),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: SelaColors.primary, width: 1.5)),
            ),
          ),
          if (!_isLoading && _classes.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _classes.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final classItem = index == 0 ? null : _classes[index - 1];
                  final classId = classItem == null ? null : int.tryParse(classItem['class_id'].toString());
                  return SelaChip(
                    classItem == null ? 'الكل' : (classItem['name'] ?? '').toString(),
                    selected: _selectedClassId == classId,
                    onTap: () {
                      _selectedClassId = classId;
                      _applyFilters();
                    },
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        bottom: !widget.embedded,
        child: Column(
          children: [
            header,
            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchStudentsData,
                color: SelaColors.primary,
                child: _buildMainContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openProfile(dynamic student) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudentProfileScreen(
          student: Map<String, dynamic>.from(student as Map),
          onEdit: () => _showStudentForm(student),
          onDelete: () => _confirmDeleteStudent(student),
        ),
      ),
    );
  }

  Widget _buildMainContent() {
    if (_isLoading || _errorMessage != null || _filteredStudents.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 360,
            child: SelaStatus(
              loading: _isLoading,
              error: _errorMessage,
              onRetry: _fetchStudentsData,
              emptyText: _students.isEmpty ? 'لا يوجد طلاب مسجّلون بعد.' : 'لا يوجد طلاب مطابقون للبحث.',
              emptyIcon: Icons.people_outline_rounded,
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        SelaGroup(children: [
          for (var i = 0; i < _filteredStudents.length; i++) _studentRow(_filteredStudents[i], i),
        ]),
      ],
    );
  }

  Widget _studentRow(dynamic student, int index) {
    final bool isActive = (student['activate'] ?? 1).toString() == '1';
    final place = [student['class_name'] ?? '', student['section_name'] ?? '']
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .join(' · ');
    return InkWell(
      onTap: () => _openProfile(student),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          border: index == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider)),
        ),
        child: Row(
          children: [
            SelaAvatar((student['name'] ?? '').toString(), size: 40, tint: index),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((student['name'] ?? '').toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: selaText(15, weight: FontWeight.w700)),
                  if (place.isNotEmpty) Text(place, style: selaText(12, color: SelaColors.muted)),
                ],
              ),
            ),
            if (!isActive) ...[
              const SelaPill('موقوف', fg: SelaColors.badFg, bg: SelaColors.badBg),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xff8B999B)),
          ],
        ),
      ),
    );
  }
}
