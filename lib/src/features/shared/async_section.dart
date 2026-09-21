import 'package:flutter/material.dart';

class AsyncSection extends StatelessWidget {
  const AsyncSection({
    required this.loader,
    required this.builder,
    this.emptyMessage = 'لا توجد بيانات حالياً.',
    super.key,
  });

  final Future<Map<String, dynamic>> Function() loader;
  final Widget Function(BuildContext context, Map<String, dynamic> data)
  builder;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: loader(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _MessageCard(message: 'تعذر تحميل البيانات.');
        }
        final data = snapshot.data;
        if (data == null || data.isEmpty) {
          return _MessageCard(message: emptyMessage);
        }
        return builder(context, data);
      },
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(padding: const EdgeInsets.all(18), child: Text(message)),
      ),
    );
  }
}
