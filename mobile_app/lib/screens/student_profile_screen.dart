import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/api_service.dart';
import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';

/// A student's file for the school admin: photo, class, a few details and one call action.
class StudentProfileScreen extends StatefulWidget {
  final Map<String, dynamic> student;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  const StudentProfileScreen({super.key, required this.student, this.onEdit, this.onDelete});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  late Map<String, dynamic> _s = widget.student;
  bool _uploading = false;
  int _photoVersion = 0;

  int get _id => int.tryParse('${widget.student['student_id'] ?? widget.student['id']}') ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await ApiService.identifyStudent(_id);
    if (!mounted || res['status'] != 'success') return;
    setState(() => _s = {...widget.student, ...Map<String, dynamic>.from(res['data']['student'] as Map)});
  }

  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: SelaColors.primary),
                title: Text('التقاط صورة', style: selaText(15, weight: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: SelaColors.primary),
                title: Text('اختيار من المعرض', style: selaText(15, weight: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1200, imageQuality: 85);
    if (file == null || !mounted) return;
    setState(() => _uploading = true);
    final res = await ApiService.uploadStudentPhoto(_id, file.path);
    if (!mounted) return;
    setState(() {
      _uploading = false;
      if (res['status'] == 'success') _photoVersion++;
    });
    selaToast(context, res['message']?.toString() ?? '', error: res['status'] != 'success');
  }

  void _call(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    if (!await launchUrl(uri) && mounted) {
      selaToast(context, 'تعذر فتح تطبيق الهاتف', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = (_s['name'] ?? '').toString();
    final place = (_s['class_name']?.toString().isNotEmpty ?? false)
        ? _s['class_name'].toString()
        : [_s['class_name'] ?? '', _s['section_name'] ?? ''].where((e) => '$e'.isNotEmpty).join(' · ');
    final phone = (_s['phone'] ?? '').toString().trim();
    final info = <(String, String)>[
      ('اسم الأم', (_s['mother'] ?? '').toString()),
      ('رقم الهاتف', phone),
      ('تاريخ الميلاد', (_s['birthday'] ?? '').toString()),
      ('الرقم الوطني', (_s['nationalid'] ?? '').toString()),
    ].where((r) => r.$2.trim().isNotEmpty).toList();
    final actions = <(String, IconData, VoidCallback?, Color)>[
      ('تعديل البيانات', Icons.edit_outlined, widget.onEdit == null
          ? null
          : () {
              Navigator.pop(context);
              widget.onEdit!();
            }, SelaColors.primary),
      ('تحديث الصورة', Icons.photo_camera_outlined, _uploading ? null : _changePhoto, SelaColors.primary),
      ('سحب الطالب', Icons.person_remove_outlined, widget.onDelete == null
          ? null
          : () {
              Navigator.pop(context);
              widget.onDelete!();
            }, SelaColors.badFg),
    ];

    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                children: [
                  Row(
                    children: [
                      SelaSquareButton(
                          icon: Icons.chevron_left_rounded, tooltip: 'رجوع', onTap: () => Navigator.pop(context)),
                      Expanded(
                        child: Text('ملف الطالب',
                            textAlign: TextAlign.center, style: selaText(18, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Container(
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: SelaColors.gold, width: 2),
                      ),
                      child: _uploading
                          ? const CircularProgressIndicator(color: SelaColors.primary)
                          : SelaAvatar(
                              name,
                              key: ValueKey(_photoVersion),
                              size: 82,
                              photoUrl: '${ApiV1.personPhoto('student', _id)}?v=$_photoVersion',
                              headers: ApiV1.imageHeaders,
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(name, textAlign: TextAlign.center, style: selaText(21, weight: FontWeight.w700)),
                  if (place.isNotEmpty)
                    Text(place, textAlign: TextAlign.center, style: selaText(14, color: SelaColors.muted)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const SizedBox(width: 10),
                        Expanded(
                          child: Material(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: const BorderSide(color: SelaColors.border)),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: actions[i].$3,
                              child: SizedBox(
                                height: 76,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(actions[i].$2, size: 22, color: actions[i].$4),
                                    const SizedBox(height: 6),
                                    Text(actions[i].$1,
                                        style: selaText(12, weight: FontWeight.w700, color: actions[i].$4)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (info.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    SelaCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < info.length; i++)
                            Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              decoration: BoxDecoration(
                                  border:
                                      i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
                              child: Row(
                                children: [
                                  Expanded(child: Text(info[i].$1, style: selaText(13, color: SelaColors.muted))),
                                  Text(info[i].$2, style: selaText(14, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (phone.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: SelaPrimaryButton('الاتصال بولي الأمر', icon: Icons.call_outlined, onPressed: () => _call(phone)),
              ),
          ],
        ),
      ),
    );
  }
}
