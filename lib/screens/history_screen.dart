import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/children_provider.dart';
import '../providers/problems_provider.dart';
import '../widgets/async_views.dart';
import '../app_theme.dart';
import 'explanation_screen.dart';

/// History of helped problems for one child, filtered by subject.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.childId});
  final String? childId;
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _childId;
  String? _watching;
  String? _subject; // null = all

  @override
  void initState() {
    super.initState();
    _childId = widget.childId;
  }

  void _ensureWatch(String? uid, String? childId) {
    if (uid == null || childId == null || _watching == childId) return;
    _watching = childId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProblemsProvider>().watch(uid, childId);
    });
  }

  Future<void> _confirmDelete(Problem p) async {
    final provider = context.read<ProblemsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this problem?'),
        content: const Text('The explanation and conversation will be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await provider.delete(p.id);
      } catch (_) {
        messenger.showSnackBar(const SnackBar(content: Text('Could not delete. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.uid;
    final kids = context.watch<ChildrenProvider>();
    final probs = context.watch<ProblemsProvider>();
    final childId = _childId ?? (kids.children.isNotEmpty ? kids.children.first.id : null);
    _ensureWatch(uid, childId);

    Widget body;
    if (kids.loading) {
      body = const LoadingView();
    } else if (kids.error != null) {
      body = ErrorView(message: kids.error!, onRetry: kids.retry);
    } else if (kids.children.isEmpty) {
      body = const EmptyView(
          icon: Icons.history, title: 'No history yet', message: 'Add a child and scan a problem to start.');
    } else {
      final list = probs.filtered(_subject);
      Widget listView;
      if (probs.loading) {
        listView = const LoadingView();
      } else if (probs.error != null) {
        listView = ErrorView(message: probs.error!, onRetry: probs.retry);
      } else if (list.isEmpty) {
        listView = EmptyView(
          icon: Icons.menu_book_outlined,
          title: _subject == null ? 'No problems yet' : 'No $_subject problems yet',
          message: 'Scan a homework problem to get started.',
        );
      } else {
        listView = ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          itemCount: list.length,
          itemBuilder: (_, i) {
            final p = list[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ExplanationScreen(problemId: p.id))),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: subjectColor(p.subject), borderRadius: BorderRadius.circular(20)),
                          child: Text(p.subject, style: const TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        Text(p.createdAt == null ? 'Just now' : DateFormat.yMMMd().format(p.createdAt!),
                            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                        if (p.status != 'ready') ...[
                          const SizedBox(width: 8),
                          Text(p.status == 'failed' ? 'Incomplete - tap to retry' : 'Preparing...',
                              style: const TextStyle(color: AppColors.error, fontSize: 12)),
                        ],
                      ]),
                      const SizedBox(height: 8),
                      Text(p.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
                    ]),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _confirmDelete(p)),
                ]),
              ),
            );
          },
        );
      }

      body = Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final c in kids.children)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: const Icon(Icons.child_care, size: 18),
                    label: Text(c.name),
                    selected: childId == c.id,
                    onSelected: (_) => setState(() => _childId = c.id),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(label: const Text('All'), selected: _subject == null, onSelected: (_) => setState(() => _subject = null)),
              ),
              for (final s in kSubjects)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(label: Text(s), selected: _subject == s, onSelected: (_) => setState(() => _subject = s)),
                ),
            ],
          ),
        ),
        Expanded(child: listView),
      ]);
    }

    return Scaffold(appBar: AppBar(title: const Text('History')), body: body);
  }
}
