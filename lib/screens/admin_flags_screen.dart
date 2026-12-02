import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../widgets/async_views.dart';

/// Reviewer screen: see flagged explanations and mark them reviewed or dismissed.
/// Only users whose Firestore document has role == 'admin' can open it (and read the data).
class AdminFlagsScreen extends StatefulWidget {
  const AdminFlagsScreen({super.key});
  @override
  State<AdminFlagsScreen> createState() => _AdminFlagsScreenState();
}

class _AdminFlagsScreenState extends State<AdminFlagsScreen> {
  late Stream<List<FlagItem>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<DbService>().flagsStream();
  }

  Color _statusColor(String s) => s == 'open' ? AppColors.accent : (s == 'reviewed' ? AppColors.success : AppColors.muted);

  Future<void> _open(FlagItem f) async {
    final db = context.read<DbService>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(f.reason),
        content: FutureBuilder<Problem?>(
          future: db.getProblem(f.problemId),
          builder: (c, snap) {
            final p = snap.data;
            return SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (f.note.isNotEmpty) Text('Parent note: ${f.note}'),
                const SizedBox(height: 12),
                if (snap.connectionState == ConnectionState.waiting) const LinearProgressIndicator(),
                if (p != null) ...[
                  Text('Problem (${p.subject}, grade ${p.grade}):', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(p.text),
                  const SizedBox(height: 8),
                  if (p.explanation != null) ...[
                    const Text('AI explanation:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(p.explanation!.allText),
                  ],
                ],
              ]),
            );
          },
        ),
        actions: [
          TextButton(
              onPressed: () {
                db.setFlagStatus(f.id, 'dismissed');
                Navigator.pop(ctx);
              },
              child: const Text('Dismiss')),
          FilledButton(
              onPressed: () {
                db.setFlagStatus(f.id, 'reviewed');
                Navigator.pop(ctx);
              },
              child: const Text('Mark reviewed')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flagged explanations')),
      body: StreamBuilder<List<FlagItem>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorView(
                message: 'Could not load flags. Only admins can see them.',
                onRetry: () => setState(() => _stream = context.read<DbService>().flagsStream()));
          }
          if (!snap.hasData) return const LoadingView();
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyView(icon: Icons.flag_outlined, title: 'No flags', message: 'Nothing to review right now.');
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (_, i) {
              final f = list[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  onTap: () => _open(f),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(f.reason, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                        if (f.note.isNotEmpty) Text(f.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text(f.createdAt == null ? '' : DateFormat.yMMMd().add_Hm().format(f.createdAt!),
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ),
                    Chip(
                      label: Text(f.status),
                      backgroundColor: _statusColor(f.status),
                    ),
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
