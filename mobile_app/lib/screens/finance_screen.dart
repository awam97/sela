import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart' as intl;
import '../widgets/receipt_sheet.dart';
import '../widgets/sela_ui.dart';
import '../services/api_v1.dart' show money;
import 'record_payment_screen.dart';

class FinanceScreen extends StatefulWidget {
  /// True when shown as a tab of the home screen (no back button).
  final bool embedded;
  const FinanceScreen({super.key, this.embedded = false});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<dynamic> _invoices = [];
  List<dynamic> _filteredInvoices = [];
  
  final TextEditingController _searchController = TextEditingController();

  double _totalAmount = 0.0;
  double _totalPaid = 0.0;
  double _totalDue = 0.0;
  String _status = 'all';

  @override
  void initState() {
    super.initState();
    _fetchFinanceData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchFinanceData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getInvoices();

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['status'] == 'success') {
          _invoices = result['invoices'] ?? [];
          _filteredInvoices = List.from(_invoices);
          _calculateTotals();
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  void _calculateTotals() {
    double amt = 0.0;
    double paid = 0.0;
    double due = 0.0;

    for (var inv in _invoices) {
      double amount = double.tryParse(inv['amount']?.toString() ?? '0') ?? 0.0;
      double amountPaid = double.tryParse(inv['amount_paid']?.toString() ?? '0') ?? 0.0;
      double amountDue = double.tryParse(inv['due']?.toString() ?? '0') ?? (amount - amountPaid);
      
      amt += amount;
      paid += amountPaid;
      due += amountDue;
    }

    _totalAmount = amt;
    _totalPaid = paid;
    _totalDue = due;
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        _filteredInvoices = List.from(_invoices);
      });
      return;
    }

    setState(() {
      _filteredInvoices = _invoices.where((inv) {
        final studentName = (inv['student_name'] ?? '').toString().toLowerCase();
        final title = (inv['title'] ?? '').toString().toLowerCase();
        final id = (inv['student_id'] ?? '').toString();
        return studentName.contains(query) || title.contains(query) || id.contains(query);
      }).toList();
    });
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return '';
    try {
      int ts = int.parse(timestamp.toString());
      if (ts.toString().length < 13) {
        ts = ts * 1000; // Convert to milliseconds
      }
      final date = DateTime.fromMillisecondsSinceEpoch(ts);
      return intl.DateFormat('yyyy/MM/dd').format(date);
    } catch (e) {
      // Try parsing as normal date string
      try {
        final date = DateTime.parse(timestamp.toString());
        return intl.DateFormat('yyyy/MM/dd').format(date);
      } catch (_) {
        return timestamp.toString();
      }
    }
  }

  Future<void> _openReceipt(dynamic invoiceId) async {
    final res = await ApiService.getReceipt(invoiceId);
    if (!mounted) return;
    if (res['status'] == 'success' && res['receipt'] is Map) {
      await showReceiptSheet(context, Map<String, dynamic>.from(res['receipt'] as Map));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res['message']?.toString() ?? 'تعذر تحميل الإيصال',
          style: GoogleFonts.ibmPlexSansArabic(color: Colors.white),
          textAlign: TextAlign.right,
        ),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  void _showInvoiceDetails(dynamic inv) {
    final primaryColor = const Color(0xff0F5161);

    double amount = double.tryParse(inv['amount']?.toString() ?? '0') ?? 0.0;
    double paid = double.tryParse(inv['amount_paid']?.toString() ?? '0') ?? 0.0;
    double due = double.tryParse(inv['due']?.toString() ?? '0') ?? (amount - paid);

    String statusText = 'غير مدفوع';
    Color statusColor = Colors.redAccent;
    Color statusBgColor = Colors.red.shade50;

    if (due <= 0) {
      statusText = 'مدفوع كاملاً';
      statusColor = const Color(0xff16a34a);
      statusBgColor = const Color(0xfff0fdf4);
    } else if (paid > 0) {
      statusText = 'مدفوع جزئياً';
      statusColor = const Color(0xffd97706);
      statusBgColor = const Color(0xfffffbeb);
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xffcbd5e1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'تفاصيل الفاتورة #${inv['invoice_id']}',
                    style: GoogleFonts.ibmPlexSansArabic(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: primaryColor,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xff64748b)),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 20, thickness: 1.2),

              _buildDetailRow(Icons.person_outline_rounded, 'اسم الطالب:', inv['student_name'] ?? 'غير محدد'),
              _buildDetailRow(Icons.fingerprint_rounded, 'معرف الطالب:', inv['student_id']?.toString() ?? '-'),
              _buildDetailRow(Icons.receipt_long_rounded, 'بيان الفاتورة:', inv['title'] ?? ''),
              
              if (inv['description'] != null && inv['description'].toString().trim().isNotEmpty)
                _buildDetailRow(Icons.description_outlined, 'الوصف المالي:', inv['description'].toString()),

              _buildDetailRow(Icons.calendar_today_rounded, 'تاريخ الإصدار:', _formatDate(inv['creation_timestamp'] ?? inv['payment_timestamp'])),
              _buildDetailRow(Icons.school_rounded, 'العام الدراسي:', inv['year'] ?? ''),
              
              if (inv['payment_method'] != null && inv['payment_method'].toString().isNotEmpty)
                _buildDetailRow(Icons.payment_rounded, 'طريقة الدفع:', inv['payment_method'].toString()),

              _buildDetailRow(Icons.info_outline_rounded, 'حالة السداد:', statusText, textValColor: statusColor),
              
              const SizedBox(height: 20),
              
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xffEEF3F2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xffDCE6E4), width: 1.2),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    _buildAmountDetailRow('المبلغ المطلوب الإجمالي:', amount, primaryColor),
                    const SizedBox(height: 8),
                    _buildAmountDetailRow('المبلغ المسدد:', paid, const Color(0xff16a34a)),
                    const Divider(height: 20, thickness: 1),
                    _buildAmountDetailRow('المبلغ المستحق المتبقي:', due, due <= 0 ? const Color(0xff16a34a) : const Color(0xffdc2626), isBold: true),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _openReceipt(inv['invoice_id']);
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.receipt_long_rounded, color: Colors.white),
                  label: Text(
                    'عرض الإيصال',
                    style: GoogleFonts.ibmPlexSansArabic(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String val, {Color? textValColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xff94a3b8)),
          const SizedBox(width: 10),
          Text(
            label,
            style: GoogleFonts.ibmPlexSansArabic(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: const Color(0xff64748b),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              val,
              style: GoogleFonts.ibmPlexSansArabic(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: textValColor ?? const Color(0xff1e293b),
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountDetailRow(String label, double val, Color color, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.ibmPlexSansArabic(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: const Color(0xff1e293b),
          ),
        ),
        Text(
          '${val.toStringAsFixed(2)} د.ل',
          style: GoogleFonts.ibmPlexSansArabic(
            fontSize: isBold ? 15 : 13,
            fontWeight: FontWeight.w900,
            color: color,
          ),
          textDirection: TextDirection.ltr,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filteredInvoices.where((inv) => _status == 'all' || _statusOf(inv) == _status).toList();
    final collected = _totalAmount > 0 ? (_totalPaid / _totalAmount).clamp(0.0, 1.0) : 0.0;
    return Scaffold(
      backgroundColor: SelaColors.bg,
      body: SafeArea(
        bottom: !widget.embedded,
        child: RefreshIndicator(
          onRefresh: _fetchFinanceData,
          color: SelaColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Row(
                children: [
                  if (!widget.embedded) ...[
                    SelaSquareButton(
                        icon: Icons.chevron_left_rounded, tooltip: 'رجوع', onTap: () => Navigator.maybePop(context)),
                    const SizedBox(width: 12),
                  ],
                  const Expanded(child: SelaPageHeader('المالية')),
                  SelaSquareButton(
                    icon: Icons.add_rounded,
                    tooltip: 'تسجيل دفعة',
                    filled: true,
                    onTap: () async {
                      final saved = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (context) => const RecordPaymentScreen()),
                      );
                      if (saved == true) _fetchFinanceData();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isLoading || _errorMessage != null)
                SizedBox(
                  height: 360,
                  child: SelaStatus(loading: _isLoading, error: _errorMessage, onRetry: _fetchFinanceData),
                )
              else ...[
                SelaCard(
                  radius: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('إجمالي الفواتير', style: selaText(13, color: SelaColors.muted)),
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: money(_totalAmount),
                            style: selaText(30, weight: FontWeight.w700, color: SelaColors.primary)),
                        TextSpan(
                            text: ' د.ل', style: selaText(15, weight: FontWeight.w700, color: SelaColors.primary)),
                      ])),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: collected.toDouble(),
                          minHeight: 10,
                          color: SelaColors.primary,
                          backgroundColor: SelaColors.gold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('المتبقي للتحصيل ${money(_totalDue)} د.ل', style: selaText(13, color: SelaColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  style: selaText(15),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم الطالب',
                    hintStyle: selaText(15, color: const Color(0xff8B999B)),
                    prefixIcon: const Icon(Icons.search_rounded, color: SelaColors.muted, size: 20),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: SelaColors.border)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: SelaColors.primary, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final f in const [
                        ('all', 'الكل'),
                        ('paid', 'مدفوعة'),
                        ('part', 'جزئية'),
                        ('unpaid', 'غير مدفوعة'),
                      ]) ...[
                        SelaChip(f.$2, selected: _status == f.$1, onTap: () => setState(() => _status = f.$1)),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const SizedBox(
                    height: 200,
                    child: SelaStatus(emptyText: 'لا توجد فواتير مطابقة.', emptyIcon: Icons.receipt_long_rounded),
                  )
                else
                  SelaGroup(children: [
                    for (var i = 0; i < rows.length; i++) _invoiceRow(rows[i], i == 0),
                  ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static double _d(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0.0;

  String _statusOf(dynamic inv) {
    final amount = _d(inv['amount']);
    final paid = _d(inv['amount_paid']);
    final due = inv['due'] == null ? amount - paid : _d(inv['due']);
    if (due <= 0) return 'paid';
    if (paid > 0) return 'part';
    return 'unpaid';
  }

  Widget _invoiceRow(dynamic inv, bool first) {
    const labels = {
      'paid': ('مدفوعة', SelaColors.okFg, SelaColors.okBg),
      'part': ('جزئية', SelaColors.warnFg, SelaColors.warnBg),
      'unpaid': ('غير مدفوعة', SelaColors.badFg, SelaColors.badBg),
    };
    final st = labels[_statusOf(inv)]!;
    return InkWell(
      onTap: () => _showInvoiceDetails(inv),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(border: first ? null : const Border(top: BorderSide(color: SelaColors.divider))),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0xffE6EFED), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.receipt_long_outlined, size: 20, color: SelaColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((inv['student_name'] ?? 'طالب').toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: selaText(15, weight: FontWeight.w700)),
                  Text((inv['title'] ?? '').toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: selaText(12, color: SelaColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${money(_d(inv['amount']))} د.ل', style: selaText(14, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                SelaPill(st.$1, fg: st.$2, bg: st.$3),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
