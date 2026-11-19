import 'package:flutter/material.dart';

import '../services/api_v1.dart';
import 'sela_ui.dart';

/// Shows a payment receipt (`{receipt}` from the API) in a bottom sheet.
Future<void> showReceiptSheet(BuildContext context, Map<String, dynamic> r, {String title = 'إيصال دفع'}) {
  final currency = r['currency']?.toString() ?? 'د.ل';
  String nameOf(dynamic v) => v is Map ? (v['name'] ?? v['label'] ?? '').toString() : (v?.toString() ?? '');

  Widget row(String label, String value, {bool strong = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(child: Text(label, style: selaText(14, color: SelaColors.muted))),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: selaText(strong ? 16 : 14, weight: strong ? FontWeight.w700 : FontWeight.w600, color: strong ? SelaColors.primary : SelaColors.ink)),
            ),
          ],
        ),
      );

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: SelaColors.border, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text(title, style: selaText(18, weight: FontWeight.w700))),
                if (r['receipt_no'] != null) Text('رقم ${r['receipt_no']}', style: selaText(13, color: SelaColors.muted)),
              ],
            ),
            if ((r['school_name']?.toString() ?? '').isNotEmpty)
              Text(r['school_name'].toString(), style: selaText(13, color: SelaColors.muted)),
            const SizedBox(height: 12),
            const Divider(color: SelaColors.divider, height: 1),
            const SizedBox(height: 6),
            if (nameOf(r['student']).isNotEmpty) row('الطالب', nameOf(r['student'])),
            if (nameOf(r['instalment']).isNotEmpty) row('القسط', nameOf(r['instalment'])),
            if ((r['date']?.toString() ?? '').isNotEmpty) row('التاريخ', r['date'].toString()),
            if (nameOf(r['method']).isNotEmpty) row('طريقة الدفع', nameOf(r['method'])),
            row('المبلغ المدفوع', '${money(toNum(r['paid']))} $currency', strong: true),
            if (r['balance_after'] != null) row('المتبقي بعدها', '${money(toNum(r['balance_after']))} $currency'),
            if ((r['note']?.toString() ?? '').isNotEmpty) row('ملاحظة', r['note'].toString()),
            if (r['overpaid'] == true) ...[
              const SizedBox(height: 8),
              const SelaPill('المبلغ أكبر من المستحق، وسُجّل كدفعة مقدمة', fg: SelaColors.warnFg, bg: SelaColors.warnBg),
            ],
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: SelaColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text('إغلاق', style: selaText(15, weight: FontWeight.w700, color: SelaColors.primary)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
