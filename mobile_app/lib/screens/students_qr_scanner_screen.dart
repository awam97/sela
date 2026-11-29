import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/api_service.dart';
import '../widgets/sela_ui.dart';
import 'student_profile_screen.dart';

/// Full-screen QR scan of a student's digital ID. The student found shows in the white panel at the bottom.
class StudentsQrScannerScreen extends StatefulWidget {
  const StudentsQrScannerScreen({super.key});

  @override
  State<StudentsQrScannerScreen> createState() => _StudentsQrScannerScreenState();
}

class _StudentsQrScannerScreenState extends State<StudentsQrScannerScreen> {
  final MobileScannerController _scanner = MobileScannerController();
  final TextEditingController _idController = TextEditingController();
  bool _searching = false;
  Map<String, dynamic>? _student;
  String? _error;

  @override
  void dispose() {
    _scanner.dispose();
    _idController.dispose();
    super.dispose();
  }

  Future<void> _identify(int id) async {
    if (_searching) return;
    setState(() {
      _searching = true;
      _error = null;
    });
    final res = await ApiService.identifyStudent(id);
    if (!mounted) return;
    setState(() {
      _searching = false;
      if (res['status'] == 'success') {
        _student = Map<String, dynamic>.from(res['data']['student'] as Map);
      } else {
        _student = null;
        _error = res['message']?.toString() ?? 'لم يتم التعرف على الطالب';
      }
    });
  }

  void _onDetect(BarcodeCapture capture) {
    if (_searching || _student != null) return;
    for (final b in capture.barcodes) {
      final id = int.tryParse(b.rawValue?.trim() ?? '');
      if (id != null) {
        _identify(id);
        return;
      }
    }
  }

  Future<void> _manualEntry() async {
    _idController.clear();
    final id = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('رقم الطالب', style: selaText(18, weight: FontWeight.w700)),
        content: TextField(
          controller: _idController,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: selaText(16),
          decoration: const InputDecoration(hintText: 'مثال: 153'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v.trim())),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('إلغاء', style: selaText(14, color: SelaColors.muted))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(_idController.text.trim())),
            child: Text('بحث', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
          ),
        ],
      ),
    );
    if (id != null) _identify(id);
  }

  Widget _corner(Alignment a) {
    const side = BorderSide(color: SelaColors.gold, width: 4);
    final top = a.y < 0, right = a.x > 0;
    return Align(
      alignment: a,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          border: Border(
            top: top ? side : BorderSide.none,
            bottom: top ? BorderSide.none : side,
            right: right ? side : BorderSide.none,
            left: right ? BorderSide.none : side,
          ),
          borderRadius: BorderRadius.only(
            topRight: top && right ? const Radius.circular(22) : Radius.zero,
            topLeft: top && !right ? const Radius.circular(22) : Radius.zero,
            bottomRight: !top && right ? const Radius.circular(22) : Radius.zero,
            bottomLeft: !top && !right ? const Radius.circular(22) : Radius.zero,
          ),
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, String tip, VoidCallback onTap) => Tooltip(
        message: tip,
        child: Material(
          color: Colors.white.withOpacity(0.12),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Icon(icon, color: Colors.white, size: 21)),
          ),
        ),
      );

  Widget _panel() {
    final s = _student;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(color: SelaColors.disabled, borderRadius: BorderRadius.circular(3)),
              ),
            ),
            const SizedBox(height: 14),
            if (_searching)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator(color: SelaColors.primary)),
              )
            else if (s != null) ...[
              Row(
                children: [
                  SelaAvatar((s['name'] ?? '').toString(), size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text((s['name'] ?? '').toString(), style: selaText(17, weight: FontWeight.w700)),
                        Text(
                          [s['class_name'] ?? '', 'رقم ${s['id'] ?? ''}']
                              .where((e) => '$e'.isNotEmpty)
                              .join(' · '),
                          style: selaText(13, color: SelaColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SelaPrimaryButton(
                'فتح ملف الطالب',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => StudentProfileScreen(student: {...s, 'student_id': s['id']})),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _student = null),
                child: Text('مسح التالي', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
              ),
            ] else ...[
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: SelaColors.badBg, borderRadius: BorderRadius.circular(14)),
                  child: Text(_error!, style: selaText(14, weight: FontWeight.w600, color: SelaColors.badFg)),
                ),
                const SizedBox(height: 8),
              ],
              TextButton(
                onPressed: _manualEntry,
                child: Text('إدخال رقم الطالب يدوياً',
                    style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff062A33),
      body: Stack(
        children: [
          Positioned.fill(child: MobileScanner(controller: _scanner, onDetect: _onDetect)),
          Positioned.fill(child: Container(color: const Color(0xff062A33).withOpacity(0.3))),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    children: [
                      _roundButton(Icons.close_rounded, 'إغلاق', () => Navigator.pop(context)),
                      const Spacer(),
                      _roundButton(Icons.flip_camera_android_outlined, 'قلب الكاميرا', () => _scanner.switchCamera()),
                      const SizedBox(width: 8),
                      _roundButton(Icons.flash_on_outlined, 'الفلاش', () => _scanner.toggleTorch()),
                    ],
                  ),
                ),
                const SizedBox(height: 56),
                SizedBox(
                  width: 240,
                  height: 240,
                  child: Stack(
                    children: [
                      _corner(Alignment.topRight),
                      _corner(Alignment.topLeft),
                      _corner(Alignment.bottomRight),
                      _corner(Alignment.bottomLeft),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text('وجّه الكاميرا نحو رمز الطالب', style: selaText(15, color: const Color(0xffBFD6D9))),
              ],
            ),
          ),
          Align(alignment: Alignment.bottomCenter, child: _panel()),
        ],
      ),
    );
  }
}
