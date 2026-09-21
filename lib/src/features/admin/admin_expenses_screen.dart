import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../shared/detail_card.dart';

class AdminExpensesScreen extends StatefulWidget {
  const AdminExpensesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  State<AdminExpensesScreen> createState() => _AdminExpensesScreenState();
}

class _AdminExpensesScreenState extends State<AdminExpensesScreen> {
  var _year = '';
  var _currency = '';
  var _total = 0;
  List<Map<String, dynamic>> _expenses = const [];
  List<Map<String, dynamic>> _categories = const [];
  var _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.apiClient.getMap('admin/expenses');
      if (mounted) {
        setState(() {
          _year = data['year']?.toString() ?? '';
          _currency = data['currency']?.toString() ?? '';
          _total = (data['total'] as num?)?.toInt() ?? 0;
          _expenses = (data['expenses'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _categories = (data['categories'] as List? ?? const [])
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

  Future<void> _openCreate() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ExpenseFormSheet(
        apiClient: widget.apiClient,
        categories: _categories,
        currency: _currency,
      ),
    );
    if (created == true) {
      _showSnack('تمت إضافة المصروف.');
      _load();
    }
  }

  Future<void> _openEdit(Map<String, dynamic> expense) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ExpenseFormSheet(
        apiClient: widget.apiClient,
        categories: _categories,
        currency: _currency,
        expense: expense,
      ),
    );
    if (updated == true) {
      _showSnack('تم تعديل المصروف.');
      _load();
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> expense) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف المصروف'),
        content: Text('حذف "${expense['title']}"؟'),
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
      await widget.apiClient.deleteMap('admin/expenses/${expense['id']}');
      _showSnack('تم حذف المصروف.');
      _load();
    } on Exception catch (error) {
      _showError(error);
    }
  }

  Future<void> _openCategories() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ExpenseCategoriesScreen(apiClient: widget.apiClient),
      ),
    );
    _load();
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
      appBar: AppBar(title: const Text('المصروفات')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openCreate,
        tooltip: 'إضافة مصروف',
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_year.isNotEmpty)
                  DetailCard(
                    title: 'إجمالي مصروفات سنة $_year',
                    trailing: _total == 0
                        ? '0 $_currency'
                        : '${_fmt(_total)} $_currency',
                  ),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.category_outlined),
                    title: const Text('فئات المصروفات'),
                    subtitle: Text(
                      _categories.isEmpty
                          ? 'لا توجد فئات بعد.'
                          : '${_categories.length} فئة',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _openCategories,
                  ),
                ),
                if (_expenses.isEmpty)
                  const DetailCard(title: 'لا توجد مصروفات لهذا العام.'),
                for (final expense in _expenses)
                  _ExpenseTile(
                    expense: expense,
                    currency: _currency,
                    onEdit: () => _openEdit(expense),
                    onDelete: () => _confirmDelete(expense),
                  ),
              ],
            ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.currency,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> expense;
  final String currency;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final categoryName = expense['category_name']?.toString() ?? '';
    final date = expense['date']?.toString() ?? '';
    final method = _methodName(expense['method']);
    final subtitle = [
      if (categoryName.isNotEmpty) categoryName,
      if (date.isNotEmpty) date,
      if (method.isNotEmpty) method,
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(expense['title']?.toString() ?? ''),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_fmt(expense['amount'])} $currency'),
            IconButton(
              onPressed: onEdit,
              tooltip: 'تعديل',
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
            IconButton(
              onPressed: onDelete,
              tooltip: 'حذف',
              icon: Icon(
                Icons.delete_outline,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseFormSheet extends StatefulWidget {
  const _ExpenseFormSheet({
    required this.apiClient,
    required this.categories,
    required this.currency,
    this.expense,
  });

  final ApiClient apiClient;
  final List<Map<String, dynamic>> categories;
  final String currency;
  final Map<String, dynamic>? expense;

  @override
  State<_ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends State<_ExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late DateTime _date;
  late int _method;
  late int? _categoryId;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    final expense = widget.expense;
    _title = TextEditingController(text: expense?['title']?.toString() ?? '');
    _amount = TextEditingController(
      text: expense?['amount'] is num ? _fmt(expense?['amount']) : '',
    );
    _description = TextEditingController(
      text: expense?['description']?.toString() ?? '',
    );
    _date = _parseDate(expense?['date']?.toString());
    _method = expense?['method'] is num
        ? (expense?['method'] as num).toInt()
        : 1;
    _categoryId = expense?['category_id'] is num
        ? (expense?['category_id'] as num).toInt()
        : null;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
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
    setState(() => _saving = true);
    try {
      final expense = widget.expense;
      final data = {
        'title': _title.text.trim(),
        'amount': double.parse(_amount.text.trim()),
        'method': _method,
        'date': _dateString,
        'category_id': _categoryId ?? 0,
        'description': _description.text.trim(),
      };
      if (expense == null) {
        await widget.apiClient.postMap('admin/expenses', data: data);
      } else {
        await widget.apiClient.putMap(
          'admin/expenses/${expense['id']}',
          data: data,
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
    final isEdit = widget.expense != null;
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
              isEdit ? 'تعديل المصروف' : 'إضافة مصروف',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'وصف المصروف'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'أدخل وصف المصروف.'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int?>(
              initialValue: _categoryId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'الفئة'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('بدون فئة'),
                ),
                for (final c in widget.categories)
                  DropdownMenuItem<int?>(
                    value: (c['id'] as num).toInt(),
                    child: Text(c['name']?.toString() ?? ''),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'المبلغ',
                suffixText: widget.currency,
              ),
              validator: (value) {
                final number = double.tryParse(value ?? '');
                if (number == null || number <= 0 || number > 100000000) {
                  return 'مبلغ غير صالح.';
                }
                return null;
              },
            ),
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

class _ExpenseCategoriesScreen extends StatefulWidget {
  const _ExpenseCategoriesScreen({required this.apiClient});

  final ApiClient apiClient;

  @override
  State<_ExpenseCategoriesScreen> createState() =>
      _ExpenseCategoriesScreenState();
}

class _ExpenseCategoriesScreenState extends State<_ExpenseCategoriesScreen> {
  final _nameController = TextEditingController();
  List<Map<String, dynamic>> _categories = const [];
  var _loading = true;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.apiClient.getMap('admin/expense-categories');
      if (mounted) {
        setState(() {
          _categories = (data['categories'] as List? ?? const [])
              .cast<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
          _loading = false;
        });
      }
    } on Exception catch (error) {
      _showSnack(
        error is ApiException && error.apiMessage.isNotEmpty
            ? error.apiMessage
            : 'حدث خطأ غير متوقع.',
      );
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<String?> _promptName(String title, String initial) async {
    _nameController.text = initial;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: _nameController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم الفئة'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_nameController.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) {
      return null;
    }
    return result;
  }

  Future<void> _add() async {
    final name = await _promptName('إضافة فئة', '');
    if (name == null) {
      return;
    }
    try {
      await widget.apiClient.postMap(
        'admin/expense-categories',
        data: {'name': name},
      );
      _load();
    } on Exception catch (error) {
      _showSnack(error);
    }
  }

  Future<void> _rename(Map<String, dynamic> category) async {
    final name = await _promptName(
      'إعادة تسمية الفئة',
      category['name']?.toString() ?? '',
    );
    if (name == null) {
      return;
    }
    try {
      await widget.apiClient.putMap(
        'admin/expense-categories/${category['id']}',
        data: {'name': name},
      );
      _load();
    } on Exception catch (error) {
      _showSnack(error);
    }
  }

  Future<void> _delete(Map<String, dynamic> category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الفئة'),
        content: Text('حذف فئة "${category['name']}"؟'),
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
      await widget.apiClient.deleteMap(
        'admin/expense-categories/${category['id']}',
      );
      _load();
    } on Exception catch (error) {
      _showSnack(error);
    }
  }

  void _showSnack(Object error) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فئات المصروفات')),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        tooltip: 'إضافة فئة',
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_categories.isEmpty)
                  const DetailCard(title: 'لا توجد فئات بعد.'),
                for (final category in _categories)
                  Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(category['name']?.toString() ?? ''),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => _rename(category),
                            tooltip: 'إعادة تسمية',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                          ),
                          IconButton(
                            onPressed: () => _delete(category),
                            tooltip: 'حذف',
                            icon: Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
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
