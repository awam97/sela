import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import '../widgets/receipt_sheet.dart';
import '../widgets/sela_ui.dart';
import 'news_screen.dart' show shortDate;

/// Student: what is left to pay this year, and each payment with its receipt.
/// API: `GET student/invoices` -> `{year, fee, paid_total, outstanding, payments: [...]}`.
class MyInvoicesScreen extends StatefulWidget {
  const MyInvoicesScreen({super.key});

  @override
  State<MyInvoicesScreen> createState() => _MyInvoicesScreenState();
}

class _MyInvoicesScreenState extends State<MyInvoicesScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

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
      final res = await ApiV1.get('student/invoices');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _data = res;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _openReceipt(Map<String, dynamic> p) async {
    try {
      final res = await ApiV1.get('student/invoices/${p['id']}/receipt');
      if (!mounted || res['receipt'] is! Map) return;
      await showReceiptSheet(context, Map<String, dynamic>.from(res['receipt']));
    } on ApiError catch (e) {
      if (mounted) selaToast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final year = _data['year']?.toString() ?? '';
    return Scaffold(
      backgroundColor: SelaColors.bg,
      appBar: selaAppBar('فواتيري', subtitle: year.isEmpty ? null : 'العام الدراسي $year'),
      body: _loading || _error != null
          ? SelaStatus(loading: _loading, error: _error, onRetry: _load)
          : RefreshIndicator(
              color: SelaColors.primary,
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (_data.containsKey('outstanding'))
                    BalanceCard(
                      fee: toNum(_data['fee']),
                      paid: toNum(_data['paid_total']),
                      remaining: toNum(_data['outstanding']),
                      currency: _data['currency']?.toString() ?? 'د.ل',
                    ),
                  const SizedBox(height: 16),
                  _payments(),
                ],
              ),
            ),
    );
  }

  Widget _payments() {
    final rows = listOf(_data['payments']);
    if (rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 24),
        child: SelaStatus(emptyText: 'لا توجد دفعات مسجلة بعد', emptyIcon: Icons.receipt_long_outlined),
      );
    }
    final currency = _data['currency']?.toString() ?? 'د.ل';
    return SelaCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            InkWell(
              onTap: () => _openReceipt(rows[i]),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(border: i == 0 ? null : const Border(top: BorderSide(color: SelaColors.divider))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_label(rows[i]), style: selaText(15, weight: FontWeight.w700)),
                          Text(_sub(rows[i]), style: selaText(13, color: SelaColors.muted)),
                        ],
                      ),
                    ),
                    Text('${money(toNum(rows[i]['paid']))} $currency', style: selaText(15, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _label(Map<String, dynamic> p) {
    final inst = p['instalment'];
    if (inst is Map && (inst['label']?.toString() ?? '').isNotEmpty) return inst['label'].toString();
    return 'دفعة';
  }

  String _sub(Map<String, dynamic> p) {
    final method = p['method'] is Map ? (p['method']['label']?.toString() ?? '') : '';
    final date = shortDate(p['date']);
    return [date, method].where((s) => s.isNotEmpty).join(' · ');
  }
}

/// "Remaining" headline with a progress bar. Used by the student and the admin payment screen.
class BalanceCard extends StatelessWidget {
  final double fee;
  final double paid;
  final double remaining;
  final String label;
  final String currency;
  const BalanceCard({
    super.key,
    required this.fee,
    required this.paid,
    required this.remaining,
    this.label = 'المتبقي عليك',
    this.currency = 'د.ل',
  });

  @override
  Widget build(BuildContext context) {
    final progress = fee > 0 ? (paid / fee).clamp(0.0, 1.0) : 0.0;
    return SelaCard(
      radius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: selaText(13, color: SelaColors.muted)),
          Text.rich(TextSpan(children: [
            TextSpan(text: money(remaining), style: selaText(32, weight: FontWeight.w700, color: SelaColors.primary, height: 1.3)),
            TextSpan(text: ' $currency', style: selaText(16, weight: FontWeight.w700, color: SelaColors.primary)),
          ])),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 8, color: SelaColors.primary, backgroundColor: SelaColors.segment),
          ),
          const SizedBox(height: 12),
          Text('دُفع ${money(paid)} من ${money(fee)} $currency', style: selaText(13, color: SelaColors.muted)),
        ],
      ),
    );
  }
}
