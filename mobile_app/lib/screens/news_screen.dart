import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/sela_ui.dart';
import 'news_compose_screen.dart';

const _months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];

/// "اليوم", "أمس" or "12 نوفمبر" for an API date ("YYYY-MM-DD" or "YYYY-MM-DD HH:MM").
String shortDate(dynamic raw) {
  final d = DateTime.tryParse(raw?.toString() ?? '');
  if (d == null) return '';
  final now = DateTime.now();
  final diff = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'أمس';
  return '${d.day} ${_months[d.month - 1]}${d.year != now.year ? ' ${d.year}' : ''}';
}

/// School news. Students read; admins also post (+) and delete (long press).
/// API: `GET news?page=` -> `{news: [{code, title, body, date, image_url, approved?, archived?}], has_more}`.
class NewsScreen extends StatefulWidget {
  final bool isAdmin;
  const NewsScreen({super.key, this.isAdmin = false});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String? _error;
  List<Map<String, dynamic>> _news = [];
  String? _open;
  Map<String, String> _imageHeaders = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiV1.get('news', query: {'page': '1'});
      final headers = await ApiV1.authHeaders();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _imageHeaders = headers;
        _news = listOf(res['news']);
        _hasMore = res['has_more'] == true;
        _page = 1;
        _open = _news.isEmpty ? null : _news.first['code']?.toString();
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _more() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final res = await ApiV1.get('news', query: {'page': '${_page + 1}'});
      if (!mounted) return;
      setState(() {
        _news.addAll(listOf(res['news']));
        _hasMore = res['has_more'] == true;
        _page++;
      });
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _compose() async {
    final posted = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NewsComposeScreen()));
    if (posted == true) _load();
  }

  Future<void> _confirmDelete(Map<String, dynamic> n) async {
    final code = n['code']?.toString();
    if (code == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف الخبر؟', style: selaText(17, weight: FontWeight.w700)),
        content: Text(n['title']?.toString() ?? '', style: selaText(14, color: SelaColors.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء', style: selaText(14, color: SelaColors.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('حذف', style: selaText(14, weight: FontWeight.w700, color: SelaColors.badFg))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiV1.delete('admin/news/$code');
      if (!mounted) return;
      selaToast(context, 'تم حذف الخبر');
      _load();
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('أخبار المدرسة', actions: [
        if (widget.isAdmin)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: IconButton.filled(
              tooltip: 'خبر جديد',
              style: IconButton.styleFrom(
                backgroundColor: SelaColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _compose,
              icon: const Icon(Icons.add_rounded, color: Colors.white),
            ),
          ),
      ]),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: _news.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 120),
                      SelaStatus(emptyText: 'لا توجد أخبار بعد', emptyIcon: Icons.campaign_outlined),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: _news.length + (_hasMore ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => i < _news.length ? _item(_news[i]) : _moreButton(),
                    ),
            ),
    );
  }

  Widget _moreButton() {
    return Center(
      child: _loadingMore
          ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(color: SelaColors.primary))
          : TextButton(
              onPressed: _more,
              child: Text('أخبار أقدم', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
            ),
    );
  }

  Widget _item(Map<String, dynamic> n) {
    final code = n['code']?.toString();
    final open = _open != null && _open == code;
    final date = shortDate(n['date']);
    final isNew = date == 'اليوم' || date == 'أمس';
    final image = n['image_url']?.toString();
    final pending = widget.isAdmin && n['approved'] == false;
    final archived = widget.isAdmin && n['archived'] == true;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => _open = open ? null : code),
        onLongPress: widget.isAdmin ? () => _confirmDelete(n) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: SelaColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (isNew) ...[
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: SelaColors.gold, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(child: Text(n['title']?.toString() ?? '', style: selaText(16, weight: FontWeight.w700, height: 1.5))),
                  Text(date, style: selaText(12, color: SelaColors.muted)),
                ],
              ),
              if (pending || archived) ...[
                const SizedBox(height: 4),
                pending
                    ? const SelaPill('بانتظار الموافقة', fg: SelaColors.warnFg, bg: SelaColors.warnBg)
                    : const SelaPill('مؤرشف', fg: SelaColors.text2, bg: SelaColors.segment),
              ],
              if ((n['body']?.toString() ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  n['body'].toString(),
                  maxLines: open ? null : 1,
                  overflow: open ? null : TextOverflow.ellipsis,
                  style: selaText(14, color: open ? SelaColors.text2 : SelaColors.muted, height: 1.8),
                ),
              ],
              if (open && image != null && image.isNotEmpty) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    ApiV1.url(image).toString(),
                    headers: _imageHeaders,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
