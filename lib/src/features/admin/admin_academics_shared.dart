import 'package:flutter/material.dart';

import '../../core/api_client.dart';

class HeaderCard extends StatelessWidget {
  const HeaderCard({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
    super.key,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(subtitle),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class AcademicTile extends StatelessWidget {
  const AcademicTile({
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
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

class SheetFrame extends StatelessWidget {
  const SheetFrame({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class FormTextField extends StatelessWidget {
  const FormTextField({
    required this.controller,
    required this.label,
    this.number = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final bool number;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return 'هذا الحقل مطلوب.';
        }
        if (number && double.tryParse(text) == null) {
          return 'أدخل رقماً صحيحاً.';
        }
        return null;
      },
    );
  }
}

class ClassPicker extends StatelessWidget {
  const ClassPicker({
    required this.classes,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<Map<String, dynamic>> classes;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: const InputDecoration(
        labelText: 'المرحلة الدراسية',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final item in classes)
          DropdownMenuItem<int>(
            value: idOf(item),
            child: Text(item['name']?.toString() ?? ''),
          ),
      ],
      validator: (value) => value == null ? 'اختر الفصل.' : null,
      onChanged: onChanged,
    );
  }
}

int idOf(Map<String, dynamic> item, [String key = 'id']) {
  return (item[key] as num?)?.toInt() ?? 0;
}

int? firstClassId(List<Map<String, dynamic>> classes) {
  return classes.isEmpty ? null : idOf(classes.first);
}

String classTypeName(Object? value) {
  final type = (value as num?)?.toInt() ?? 0;
  return type == 0 ? 'أعمال + امتحان' : 'فترات/التقييم';
}

String fmt(Object? value, [String empty = '0']) {
  if (value is num) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }
  final text = value?.toString() ?? '';
  return text.isEmpty ? empty : text;
}

void showSheetError(BuildContext context, Object error) {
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
