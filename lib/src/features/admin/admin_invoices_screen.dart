import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminInvoicesScreen extends StatefulWidget {
  const AdminInvoicesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminInvoicesScreen> createState() => _AdminInvoicesScreenState();
}

class _AdminInvoicesScreenState extends State<AdminInvoicesScreen> {
  List<Map<String, dynamic>> _classes = const [];
  int? _classId;
  bool _pickupsLoading = true;

  var _year = '';
  var _currency = '';
  var _fee = 0;
  List<Map<String, dynamic>> _students = const [];
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final data = await widget.apiClient.getMap('admin/classes');
      if (mounted) {
        setState(() {
          _classes = (data['classes'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _pickupsLoading = false;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _pickupsLoading = false);
      }
    }
  }

  Future<void> _loadData() async {
    final classId = _classId;
    if (classId == null) {
      return;
    }
    setState(() {
      _loading = true;
      _students = const [];
    });
    try {
      final data = await widget.apiClient.getMap(
        'admin/invoices',
        queryParameters: {'class_id': '$classId'},
      );
      if (mounted) {
        setState(() {
          _year = data['year']?.toString() ?? '';
          _currency = data['currency']?.toString() ?? '';
          _fee = (data['fee'] as num?)?.toInt() ?? 0;
          _students = (data['students'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loading = false;
        });
      }
    } on Exception catch (error) {
      _showError(error);
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openCreate(Map<String, dynamic> student) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _InvoiceFormSheet(
        apiClient: widget.apiClient,
        classId: _classId,
        student: student,
        currency: _currency,
        fee: _fee,
      ),
    );
    if (created == true) {
      _showSnack('تمت إضافة القسط.');
      _loadData();
    }
  }

  Future<void> _openEdit(
    Map<String, dynamic> student,
    Map<String, dynamic> invoice,
  ) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _InvoiceFormSheet(
        apiClient: widget.apiClient,
        student: student,
        currency: _currency,
        fee: _fee,
        invoice: invoice,
      ),
    );
    if (updated == true) {
      _showSnack('تم تعديل القسط.');
      _loadData();
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> invoice) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف القسط'),
        content: Text('حذف قسط "${invoice['title']}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await widget.apiClient.deleteMap('admin/invoices/${invoice['id']}');
      _showSnack('تم حذف القسط.');
      _loadData();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error is ApiException && error.apiMessage.isNotEmpty
              ? error.apiMessage
              : 'حدث خطأ غير متوقع.',
        ),
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأقساط والمدفوعات')),
      body: _pickupsLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: _classId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'الصف'),
                  items: [
                    for (final c in _classes)
                      DropdownMenuItem<int?>(
                        value: (c['id'] as num).toInt(),
                        child: Text(c['name']?.toString() ?? ''),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _classId = value;
                      _students = const [];
                    });
                    _loadData();
                  },
                ),
                const SizedBox(height: 12),
                if (_classId == null)
                  const DetailCard(title: 'اختر الصف لعرض أقساط الطلاب.')
                else if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  if (_year.isNotEmpty)
                    DetailCard(title: 'العام الدراسي $_year'),
                  DetailCard(
                    title: 'الرسوم السنوية',
                    trailing: '${_fmt(_fee)} $_currency',
                    subtitle: 'المبلغ الافتراضي لقسط جديد لكل طالب.',
                  ),
                  for (final student in _students)
                    _StudentInvoicesCard(
                      student: student,
                      currency: _currency,
                      onAdd: () => _openCreate(student),
                      onEdit: (invoice) => _openEdit(student, invoice),
                      onDelete: _confirmDelete,
                    ),
                ],
              ],
            ),
    );
  }
}

class _StudentInvoicesCard extends StatelessWidget {
  const _StudentInvoicesCard({
    required this.student,
    required this.currency,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> student;
  final String currency;
  final VoidCallback onAdd;
  final ValueChanged<Map<String, dynamic>> onEdit;
  final ValueChanged<Map<String, dynamic>> onDelete;

  @override
  Widget build(BuildContext context) {
    final invoices = (student['invoices'] as List? ?? const []).cast<Map>();
    final paid = (student['paid_total'] as num?)?.toDouble();
    final due = (student['due_total'] as num?)?.toDouble();
    return DetailCard(
      title: student['name']?.toString() ?? '',
      trailing: paid == null ? null : 'المتبقي ${_fmt(due)} $currency',
      subtitle: paid == null ? null : 'المدفوع ${_fmt(paid)} $currency',
      children: [
        if (invoices.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text('لا توجد أقساط بعد.'),
          ),
        for (final invoice in invoices)
          _InvoiceRow(
            invoice: Map<String, dynamic>.from(invoice),
            currency: currency,
            onEdit: () => onEdit(Map<String, dynamic>.from(invoice)),
            onDelete: () => onDelete(Map<String, dynamic>.from(invoice)),
          ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('إضافة قسط'),
          ),
        ),
      ],
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.invoice,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> invoice;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final title = invoice['title']?.toString() ?? '';
    final date = invoice['date']?.toString() ?? '';
    final method = _methodName(invoice['method']);
    final paid = (invoice['paid'] as num?)?.toDouble() ?? 0;
    final due = (invoice['due'] as num?)?.toDouble() ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title · $date',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'المدفوع: ${_fmt(paid)} $currency · المتبقي: ${_fmt(due)} $currency'
                  '${method.isEmpty ? '' : ' · $method'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            tooltip: 'تعديل',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'حذف',
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.delete_outline,
              size: 20,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _InvoiceFormSheet extends StatefulWidget {
  const _InvoiceFormSheet({
    required this.apiClient,
    required this.student,
    required this.currency,
    required this.fee,
    this.classId,
    this.invoice,
  });

  final ApiClient apiClient;
  final int? classId;
  final Map<String, dynamic> student;
  final Map<String, dynamic>? invoice;
  final String currency;
  final int fee;

  @override
  State<_InvoiceFormSheet> createState() => _InvoiceFormSheetState();
}

class _InvoiceFormSheetState extends State<_InvoiceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _paid;
  late final TextEditingController _description;
  late DateTime _date;
  late int _method;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final invoice = widget.invoice;
    _title = TextEditingController(text: invoice?['title']?.toString() ?? '');
    _amount = TextEditingController(
      text: invoice != null
          ? _fmt(invoice['amount'])
          : widget.fee > 0
          ? _fmt(widget.fee)
          : '',
    );
    _paid = TextEditingController(
      text: invoice?['paid'] is num ? _fmt(invoice?['paid']) : '0',
    );
    _description = TextEditingController(
      text: invoice?['description']?.toString() ?? '',
    );
    _date = _parseDate(invoice?['date']?.toString());
    _method = invoice?['method'] is num
        ? (invoice?['method'] as num).toInt()
        : 1;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _paid.dispose();
    _description.dispose();
    super.dispose();
  }

  static DateTime _parseDate(String? value) {
    if (value == null || value.isEmpty) {
      return DateTime.now();
    }
    final parts = value.split('-');
    if (parts.length != 3) {
      return DateTime.now();
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return DateTime.now();
    }
    return DateTime(year, month, day);
  }

  String get _dateString {
    final d = _date;
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final amount = double.parse(_amount.text.trim());
    final paid = double.tryParse(_paid.text.trim()) ?? 0;
    if (paid < 0 || paid > amount) {
      _showSnack('المبلغ المدفوع أكبر من قيمة القسط.');
      return;
    }
    setState(() => _saving = true);
    try {
      final invoice = widget.invoice;
      if (invoice == null) {
        await widget.apiClient.postMap(
          'admin/invoices',
          data: {
            'class_id': widget.classId,
            'student_id': widget.student['student_id'],
            'title': _title.text.trim(),
            'amount': amount,
            'paid': paid,
            'method': _method,
            'date': _dateString,
            'description': _description.text.trim(),
          },
        );
      } else {
        await widget.apiClient.putMap(
          'admin/invoices/${invoice['id']}',
          data: {
            'title': _title.text.trim(),
            'amount': amount,
            'paid': paid,
            'method': _method,
            'date': _dateString,
            'description': _description.text.trim(),
          },
        );
      }
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on Exception catch (error) {
      _showSnack(
        error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'حدث خطأ غير متوقع.',
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.invoice != null;
    final currentDue = widget.invoice?['due'];
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              isEdit ? 'تعديل القسط' : 'إضافة قسط',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text('الطالب: ${widget.student['name']}'),
            if (isEdit)
              Text(
                'الطالب لا يتغير عند التعديل.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'عنوان القسط'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'أدخل عنوان القسط.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'قيمة القسط',
                suffixText: widget.currency,
              ),
              validator: (value) {
                final number = double.tryParse(value ?? '');
                if (number == null || number <= 0 || number > 100000000) {
                  return 'قيمة غير صالحة.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _paid,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'المبلغ المدفوع',
                suffixText: widget.currency,
              ),
              validator: (value) {
                final number = double.tryParse(value ?? '');
                if (number == null || number < 0) {
                  return 'قيمة غير صالحة.';
                }
                return null;
              },
            ),
            if (isEdit && currentDue is num)
              Text('متبقٍ حالياً: ${_fmt(currentDue)} ${widget.currency}'),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: _method,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'نوع الدفع'),
              items: const [
                DropdownMenuItem<int>(value: 1, child: Text('نقدي')),
                DropdownMenuItem<int>(value: 2, child: Text('صك')),
                DropdownMenuItem<int>(value: 3, child: Text('آخر')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _method = value);
                }
              },
            ),
            const SizedBox(height: 14),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(_dateString),
              trailing: const Text('تغيير اليوم'),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'ملاحظات (اختياري)'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: Text(_saving ? 'جار الحفظ...' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }
}

String _methodName(dynamic method) {
  switch (method?.toString()) {
    case '1':
      return 'نقدي';
    case '2':
      return 'صك';
    case '3':
      return 'آخر';
    default:
      return '';
  }
}

String _fmt(dynamic value) {
  if (value is! num) {
    return value?.toString() ?? '';
  }
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
