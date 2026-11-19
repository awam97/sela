import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// Admin: post a news item to every student in the school. Pops `true` when posted.
class NewsComposeScreen extends StatefulWidget {
  const NewsComposeScreen({super.key});

  @override
  State<NewsComposeScreen> createState() => _NewsComposeScreenState();
}

class _NewsComposeScreenState extends State<NewsComposeScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _imagePath;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(() => setState(() {}));
    _body.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
    if (file != null && mounted) setState(() => _imagePath = file.path);
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      final res = await ApiV1.upload(
        'admin/news',
        {'title': _title.text.trim(), 'body': _body.text.trim()},
        {if (_imagePath != null) 'image': _imagePath!},
      );
      if (!mounted) return;
      final approved = res['news'] is Map ? res['news']['approved'] != false : true;
      selaToast(context, approved ? 'تم نشر الخبر' : 'تم حفظ الخبر، وسيظهر للطلاب بعد موافقة مالك المدرسة');
      Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      selaToast(context, e.message, error: true);
    }
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.primary, width: 2)),
      );

  @override
  Widget build(BuildContext context) {
    final ready = _title.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('خبر جديد'),
      bottomNavigationBar: SelaBottomBar(
        label: 'نشر الخبر',
        caption: 'يظهر لجميع طلاب المدرسة',
        busy: _sending,
        onPressed: ready ? _send : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('العنوان', style: selaText(14, weight: FontWeight.w600, color: SelaColors.text2)),
          const SizedBox(height: 8),
          TextField(controller: _title, textInputAction: TextInputAction.next, style: selaText(16), decoration: _field('مثال: عطلة منتصف الفصل')),
          const SizedBox(height: 18),
          Text('النص', style: selaText(14, weight: FontWeight.w600, color: SelaColors.text2)),
          const SizedBox(height: 8),
          TextField(controller: _body, minLines: 6, maxLines: 12, style: selaText(15, height: 1.8), decoration: _field('اكتب الخبر هنا')),
          const SizedBox(height: 18),
          if (_imagePath == null)
            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined, color: SelaColors.text2),
              label: Text('إضافة صورة (اختياري)', style: selaText(14, weight: FontWeight.w600, color: SelaColors.text2)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                side: const BorderSide(color: SelaColors.disabled, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            )
          else
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(File(_imagePath!), height: 180, width: double.infinity, fit: BoxFit.cover),
                ),
                PositionedDirectional(
                  top: 8,
                  end: 8,
                  child: IconButton.filled(
                    tooltip: 'إزالة الصورة',
                    style: IconButton.styleFrom(backgroundColor: Colors.white),
                    onPressed: () => setState(() => _imagePath = null),
                    icon: const Icon(Icons.close_rounded, color: SelaColors.ink),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
