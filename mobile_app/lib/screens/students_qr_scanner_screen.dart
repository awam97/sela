import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/api_service.dart';
import '../services/app_titles.dart';

class StudentsQrScannerScreen extends StatefulWidget {
  const StudentsQrScannerScreen({Key? key}) : super(key: key);

  @override
  State<StudentsQrScannerScreen> createState() => _StudentsQrScannerScreenState();
}

class _StudentsQrScannerScreenState extends State<StudentsQrScannerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  final TextEditingController _idController = TextEditingController();
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isSearching = false;
  String? _scanErrorMessage;

  @override
  void initState() {
    super.initState();
    // Setup pulse scan laser animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _idController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _handleIdentifyStudent(int studentId) async {
    setState(() {
      _isSearching = true;
      _scanErrorMessage = null;
    });

    final result = await ApiService.identifyStudent(studentId);

    setState(() {
      _isSearching = false;
    });

    if (result['status'] == 'success') {
      if (mounted) {
        _showStudentProfileSheet(context, result['data']);
      }
    } else {
      setState(() {
        _scanErrorMessage = result['message'];
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'فشل التعرف على الطالب',
              style: GoogleFonts.ibmPlexSansArabic(color: Colors.white),
              textAlign: TextAlign.right,
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _showStudentProfileSheet(BuildContext context, Map<String, dynamic> data) {
    final student = data['student'] ?? {};
    final attendance = data['attendance'] as List? ?? [];
    final name = student['name'] ?? 'طالب';
    final className = student['class_name'] ?? 'غير معين';
    final schoolName = student['school_name'] ?? 'مدرسة السيلا';
    final phone = student['phone'] ?? 'غير مسجل';
    final mother = student['mother'] ?? 'غير مسجل';
    final nationalid = student['nationalid'] ?? 'غير مسجل';
    final birthday = student['birthday'] ?? 'غير مسجل';
    final parent = student['parent_name'] ?? 'غير مسجل';
    final id = student['id'] ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.50,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: ListView(
                controller: scrollController,
                children: [
                  // Handle indicator bar
                  Center(
                    child: Container(
                      width: 50,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Header with Gold-Border Avatar
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [Color(0xff0F5161), Color(0xffB49C27)],
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.grey.shade100,
                            child: Text(
                              name.isNotEmpty ? name[0] : 'ط',
                              style: GoogleFonts.ibmPlexSansArabic(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xff0F5161),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          name,
                          style: GoogleFonts.ibmPlexSansArabic(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xff0F5161),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xffB49C27).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            '$schoolName | $className',
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xffB49C27),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Student Details Grid Header
                  Text(
                    'البيانات الشخصية والدراسية',
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xff0F5161),
                    ),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 16),
                  // Modern Grid of Student Details
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xffEEF3F2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xffDCE6E4)),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildDetailRow('رقم المعرف للطالب', '#$id', Icons.fingerprint_rounded),
                        const Divider(color: Color(0xffDCE6E4)),
                        _buildDetailRow('اسم الأم', mother, Icons.face_retouching_natural_rounded),
                        const Divider(color: Color(0xffDCE6E4)),
                        _buildDetailRow('الرقم الوطني', nationalid, Icons.credit_card_rounded),
                        const Divider(color: Color(0xffDCE6E4)),
                        _buildDetailRow('تاريخ الميلاد', birthday, Icons.calendar_month_rounded),
                        const Divider(color: Color(0xffDCE6E4)),
                        _buildDetailRow('رقم الهاتف', phone, Icons.phone_android_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Recent Attendance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xffE3EFEF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'آخر 10 أيام',
                          style: GoogleFonts.ibmPlexSansArabic(fontSize: 11, color: const Color(0xff0F5161), fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        'سجل الحضور والغياب الأخير',
                        style: GoogleFonts.ibmPlexSansArabic(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xff0F5161),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (attendance.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xffEEF3F2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xffDCE6E4)),
                      ),
                      child: Center(
                        child: Text(
                          'لا يوجد سجل حضور وغياب مسجل لهذا الطالب بعد.',
                          style: GoogleFonts.ibmPlexSansArabic(color: const Color(0xff64748b), fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ] else ...[
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: attendance.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final record = attendance[index];
                        final dateStr = record['date'] ?? '';
                        final status = record['status'] ?? 'absent';
                        final isPresent = status == 'present' || status == '1';

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isPresent ? const Color(0xfff0fdf4) : const Color(0xfffef2f2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isPresent ? const Color(0xffbbf7d0) : const Color(0xfffecaca),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isPresent ? const Color(0xff16a34a) : const Color(0xffdc2626),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  isPresent ? 'حاضر' : 'غائب',
                                  style: GoogleFonts.ibmPlexSansArabic(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                dateStr,
                                style: GoogleFonts.ibmPlexSansArabic(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isPresent ? const Color(0xff15803d) : const Color(0xffb91c1c),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 36),

                  // Close button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff0F5161),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: Text(
                        'إغلاق بطاقة الطالب',
                        style: GoogleFonts.ibmPlexSansArabic(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: const Color(0xff0F5161),
              ),
              textAlign: TextAlign.left,
            ),
          ),
          const SizedBox(width: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.ibmPlexSansArabic(
                  fontSize: 13,
                  color: const Color(0xff64748b),
                ),
                textAlign: TextAlign.right,
              ),
              const SizedBox(width: 8),
              Icon(icon, color: const Color(0xffB49C27), size: 20),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppTitles.qrScanner,
          style: GoogleFonts.ibmPlexSansArabic(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xff0F5161),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Beautiful Animated Laser Scanning Overlay View
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    border: Border.all(color: const Color(0xffB49C27), width: 3),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xffE3EFEF),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Real Camera Mobile Scanner Viewport
                      MobileScanner(
                        controller: _scannerController,
                        onDetect: (capture) {
                          if (_isSearching) return;
                          final List<Barcode> barcodes = capture.barcodes;
                          for (final barcode in barcodes) {
                            final String? rawValue = barcode.rawValue;
                            if (rawValue != null && rawValue.isNotEmpty) {
                              final int? id = int.tryParse(rawValue);
                              if (id != null) {
                                _handleIdentifyStudent(id);
                                break;
                              }
                            }
                          }
                        },
                      ),
                      
                      // Pulsating laser animation
                      AnimatedBuilder(
                        animation: _animationController,
                        builder: (context, child) {
                          return Positioned(
                            top: 40 + (_animationController.value * 190),
                            left: 20,
                            right: 20,
                            child: Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xffB49C27),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0xffB49C27),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      // Overlay Instruction
                      Positioned(
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            AppTitles.lblQrInstruction,
                            style: GoogleFonts.ibmPlexSansArabic(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Premium Camera Controls Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _scannerController.toggleTorch(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xff0F5161),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xffDCE6E4)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  icon: const Icon(Icons.flash_on_rounded, size: 18),
                  label: Text('الفلاش', style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () => _scannerController.switchCamera(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xff0F5161),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xffDCE6E4)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                  icon: const Icon(Icons.flip_camera_ios_rounded, size: 18),
                  label: Text('قلب الكاميرا', style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 24),
 
            // Quick Tester Grid for PC/Chrome Browser Previews
            Text(
              'محاكاة المسح السريع للطلاب (للاختبار والويب)',
              style: GoogleFonts.ibmPlexSansArabic(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xff0F5161)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildQuickTestButton('طالب (محمد)', 1),
                _buildQuickTestButton('طالبة (فاطمة)', 2),
                _buildQuickTestButton('طالب (أحمد)', 3),
              ],
            ),
            const SizedBox(height: 28),
 
            // Divider or manual input
            Row(
              children: [
                const Expanded(child: Divider(color: Color(0xffDCE6E4))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'أو أدخل معرف الطالب يدوياً',
                    style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, color: const Color(0xff94a3b8)),
                  ),
                ),
                const Expanded(child: Divider(color: Color(0xffDCE6E4))),
              ],
            ),
            const SizedBox(height: 20),
 
            // Manual Search Textfield
            TextField(
              controller: _idController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'رقم معرف الطالب (مثال: 1)',
                labelStyle: GoogleFonts.ibmPlexSansArabic(color: const Color(0xff64748b), fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xff0F5161)),
                filled: true,
                fillColor: const Color(0xffEEF3F2),
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xffDCE6E4), width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: Color(0xff0F5161), width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
 
            // Submit Manual ID Identification Button
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _isSearching
                    ? null
                    : () {
                        final text = _idController.text.trim();
                        if (text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'الرجاء إدخال رقم المعرف أولاً',
                                style: GoogleFonts.ibmPlexSansArabic(),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          );
                          return;
                        }
                        final id = int.tryParse(text);
                        if (id == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'الرجاء إدخال رقم صحيح فقط',
                                style: GoogleFonts.ibmPlexSansArabic(),
                                textAlign: TextAlign.right,
                              ),
                            ),
                          );
                          return;
                        }
                        _handleIdentifyStudent(id);
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff0F5161),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isSearching
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.verified_user_rounded, color: Colors.white),
                          const SizedBox(width: 8),
                          Text(
                            'التحقق من هوية الطالب',
                            style: GoogleFonts.ibmPlexSansArabic(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
 
  Widget _buildQuickTestButton(String label, int studentId) {
    return ElevatedButton(
      onPressed: _isSearching ? null : () => _handleIdentifyStudent(studentId),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff0F5161),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xffDCE6E4), width: 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
      child: Text(
        label,
        style: GoogleFonts.ibmPlexSansArabic(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}
