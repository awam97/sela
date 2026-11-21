import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_v1.dart';
import '../widgets/receipt_sheet.dart';
import '../widgets/sela_ui.dart';

/// Admin: record a fee payment for a student and show its receipt.
/// API: `GET admin/payments/students/{id}` (account) and `POST admin/payments` -> `{receipt}`.
class RecordPaymentScreen extends StatefulWidget {
  final int? studentId;
  const RecordPaymentScreen({super.key, this.studentId});

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  static const _methods = [('cash', 'نقداً'), ('cheque', 'صك'), ('transfer', 'تحويل')];

  final _amount = TextEditingController();
  Map<String, dynamic>? _account;
  bool _loadingAccount = false;
  String _method = 'cash';
  int _instalment = 1;
  bool _saving = false;
  // One id per payment attempt, so a retry after a network error is not recorded twice.
  String _requestId = _newRequestId();

  static String _newRequestId() {
    final r = Random.secure();
    return List.generate(24, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[r.nextInt(36)]).join();
  }

  @override
  void initState() {
    super.initState();
    _amount.addListener(() => setState(() {}));
    if (widget.studentId != null) _loadAccount(widget.studentId!);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double get _remaining => toNum(_account?['outstanding']);
  double get _value => toNum(_amount.text.replaceAll(',', ''));
  String get _currency => _account?['currency']?.toString() ?? 'د.ل';

  Future<void> _loadAccount(int id) async {
    setState(() => _loadingAccount = true);
    try {
      final res = await ApiV1.get('admin/payments/students/$id');
      if (!mounted) return;
      setState(() {
        _account = res;
        _loadingAccount = false;
        _requestId = _newRequestId();
        // Default to the second term once the first one is fully covered.
        final inst = listOf(res['instalments']);
        _instalment = inst.length > 1 && toNum(inst.first['paid']) >= toNum(res['fee']) / 2 ? 2 : 1;
        if (_amount.text.isEmpty && _remaining > 0) _amount.text = _fmtInput(min(_remaining, 500));
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _loadingAccount = false);
      selaToast(context, e.message, error: true);
    }
  }

  String _fmtInput(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Future<void> _pickStudent() async {
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SelaColors.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _StudentPicker(),
    );
    final id = picked == null ? null : int.tryParse((picked['id'] ?? picked['student_id']).toString());
    if (id != null) {
      setState(() {
        _account = null;
        _amount.clear();
      });
      _loadAccount(id);
    }
  }

  Future<void> _save() async {
    final student = _account?['student'];
    final id = student is Map ? int.tryParse(student['id'].toString()) : null;
    if (id == null || _value <= 0) return;
    setState(() => _saving = true);
    try {
      final res = await ApiV1.post('admin/payments', {
        'student_id': id,
        'amount': _fmtInput(_value),
        'method': _method,
        'instalment': _instalment,
        'request_id': _requestId,
      });
      if (!mounted) return;
      if (res['receipt'] is Map) {
        await showReceiptSheet(context, Map<String, dynamic>.from(res['receipt']), title: 'تم تسجيل الدفعة');
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _account != null && _value > 0;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('تسجيل دفعة'),
      bottomNavigationBar: SelaBottomBar(
        label: 'حفظ وإصدار إيصال',
        caption: _account == null ? null : _afterText(),
        busy: _saving,
        onPressed: ready ? _save : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _studentChip(),
          if (_loadingAccount)
            const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator(color: SelaColors.primary))),
          if (_account != null && !_loadingAccount) ...[
            const SizedBox(height: 18),
            _amountCard(),
            const SizedBox(height: 18),
            _segment('القسط', [
              for (final i in _instalments()) (i.$1, i.$2),
            ], _instalment.toString(), (v) => setState(() => _instalment = int.parse(v))),
            const SizedBox(height: 18),
            _segment('طريقة الدفع', [for (final m in _methods) (m.$1, m.$2)], _method, (v) => setState(() => _method = v)),
          ],
        ],
      ),
    );
  }

  List<(String, String)> _instalments() {
    final list = listOf(_account?['instalments']);
    if (list.isEmpty) return const [('1', 'الفصل الأول'), ('2', 'الفصل الثاني')];
    return [for (final i in list) (i['key'].toString(), i['label']?.toString() ?? 'القسط ${i['key']}')];
  }

  String _afterText() {
    final left = _remaining - _value;
    if (_value <= 0) return 'المتبقي ${money(_remaining)} $_currency';
    if (left > 0.004) return 'يتبقى بعدها ${money(left)} $_currency';
    if (left > -0.005) return 'تُسدَّد الرسوم بالكامل';
    return 'المبلغ أكبر من المتبقي، وسيُسجَّل الفرق كدفعة مقدمة';
  }

  Widget _studentChip() {
    final student = _account?['student'];
    final name = student is Map ? student['name']?.toString() ?? '' : '';
    final cls = _account?['class'] is Map ? _account!['class']['name']?.toString() ?? '' : '';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _saving ? null : _pickStudent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: SelaColors.border)),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: SelaColors.tint,
                child: name.isEmpty
                    ? const Icon(Icons.person_search_rounded, color: SelaColors.primary)
                    : Text(name.characters.first, style: selaText(17, weight: FontWeight.w700, color: SelaColors.primary)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: name.isEmpty
                    ? Text('اختر الطالب', style: selaText(16, weight: FontWeight.w700))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: selaText(16, weight: FontWeight.w700)),
                          Text(
                            'المتبقي ${money(_remaining)} من ${money(toNum(_account?['fee']))} $_currency${cls.isEmpty ? '' : ' · $cls'}',
                            style: selaText(13, color: SelaColors.muted),
                          ),
                        ],
                      ),
              ),
              Text(name.isEmpty ? 'اختيار' : 'تغيير', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _amountCard() {
    final quick = <(String, double)>[
      if (_remaining > 500) ('500', 500),
      if (_remaining > 1000) ('1,000', 1000),
      if (_remaining > 0) ('كامل المتبقي', _remaining),
    ];
    return SelaCard(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          Text('المبلغ المدفوع', style: selaText(13, color: SelaColors.muted)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              IntrinsicWidth(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 80),
                  child: TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                    textAlign: TextAlign.center,
                    style: selaText(40, weight: FontWeight.w700, color: SelaColors.primary),
                    decoration: const InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: '0',
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(_currency, style: selaText(18, weight: FontWeight.w700, color: SelaColors.primary)),
            ],
          ),
          if (quick.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final q in quick)
                  _chip(q.$1, (_value - q.$2).abs() < 0.005, () => _amount.text = _fmtInput(q.$2)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? SelaColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: on ? null : Border.all(color: SelaColors.border),
        ),
        child: Text(label, style: selaText(13, weight: FontWeight.w700, color: on ? Colors.white : SelaColors.text2)),
      ),
    );
  }

  Widget _segment(String title, List<(String, String)> options, String value, ValueChanged<String> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: selaText(14, weight: FontWeight.w600, color: SelaColors.text2)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: SelaColors.segment, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              for (final o in options)
                Expanded(
                  child: Semantics(
                    selected: o.$1 == value,
                    button: true,
                    child: GestureDetector(
                      onTap: () => onPick(o.$1),
                      child: Container(
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: o.$1 == value ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(o.$2,
                              style: selaText(14,
                                  weight: o.$1 == value ? FontWeight.w700 : FontWeight.w600,
                                  color: o.$1 == value ? SelaColors.primary : SelaColors.muted)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Searchable list of the school's students (`GET admin/students`).
class _StudentPicker extends StatefulWidget {
  const _StudentPicker();

  @override
  State<_StudentPicker> createState() => _StudentPickerState();
}

class _StudentPickerState extends State<_StudentPicker> {
  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  String? _error;
  String _q = '';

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
      final res = await ApiV1.get('admin/students');
      if (!mounted) return;
      setState(() {
        _all = listOf(res['students']);
        _loading = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  String _className(Map<String, dynamic> s) {
    if (s['class'] is Map) return s['class']['name']?.toString() ?? '';
    return (s['class_name'] ?? '').toString();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty
        ? _all
        : _all.where((s) => (s['name'] ?? '').toString().toLowerCase().contains(q) || '${s['id'] ?? s['student_id']}' == q).toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('اختر الطالب', style: selaText(18, weight: FontWeight.w700)),
            const SizedBox(height: 12),
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _q = v),
              style: selaText(15),
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو الرقم',
                prefixIcon: const Icon(Icons.search_rounded, color: SelaColors.muted),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.border)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: SelaColors.primary, width: 2)),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading || _error != null
                  ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
                  : list.isEmpty
                      ? const SelaStatus(emptyText: 'لا يوجد طالب بهذا الاسم', emptyIcon: Icons.person_off_outlined)
                      : ListView.separated(
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: SelaColors.divider),
                          itemBuilder: (_, i) {
                            final s = list[i];
                            final cls = _className(s);
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                              title: Text(s['name']?.toString() ?? '', style: selaText(15, weight: FontWeight.w700)),
                              subtitle: cls.isEmpty ? null : Text(cls, style: selaText(13, color: SelaColors.muted)),
                              onTap: () => Navigator.pop(context, s),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
