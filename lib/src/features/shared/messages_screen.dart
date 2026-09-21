import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'async_section.dart';
import 'detail_card.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({required this.apiClient, super.key});

  final ApiClient apiClient;

  @override
  Widget build(BuildContext context) {
    return AsyncSection(
      loader: () => apiClient.getMap('messages/threads'),
      builder: (context, data) {
        final threads = (data['threads'] as List? ?? const []);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (threads.isEmpty) const DetailCard(title: 'لا توجد رسائل'),
            for (final thread in threads.cast<Map>())
              Card(
                child: ListTile(
                  title: Text(
                    ((thread['with'] as Map?)?['name'] ?? '').toString(),
                  ),
                  subtitle: Text(thread['preview']?.toString() ?? ''),
                  trailing: Text('${thread['unread'] ?? 0}'),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ThreadScreen(
                          apiClient: apiClient,
                          code: thread['thread']?.toString() ?? '',
                          title: ((thread['with'] as Map?)?['name'] ?? '')
                              .toString(),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class ThreadScreen extends StatefulWidget {
  const ThreadScreen({
    required this.apiClient,
    required this.code,
    required this.title,
    super.key,
  });

  final ApiClient apiClient;
  final String code;
  final String title;

  @override
  State<ThreadScreen> createState() => _ThreadScreenState();
}

class _ThreadScreenState extends State<ThreadScreen> {
  final _reply = TextEditingController();
  late Future<Map<String, dynamic>> _future;
  var _sending = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() {
    return widget.apiClient.getMap('messages/threads/${widget.code}');
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);
    await widget.apiClient.postMap(
      'messages/threads/${widget.code}/reply',
      data: {'text': text},
    );
    _reply.clear();
    setState(() {
      _sending = false;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages =
                    (snapshot.data?['messages'] as List? ?? const []);
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final message in messages.cast<Map>())
                      Align(
                        alignment: message['mine'] == true
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Card(
                          color: message['mine'] == true
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(message['text']?.toString() ?? ''),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reply,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'اكتب رداً'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: const Text('إرسال'),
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
