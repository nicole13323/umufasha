import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/children_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/async_views.dart';
import 'child_form_screen.dart';
import 'history_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

/// Bottom navigation (Home, History, Settings) + big Scan button.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: const [HomeTab(), HistoryScreen(), SettingsScreen()]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.text,
        icon: const Icon(Icons.photo_camera),
        label: const Text('Scan a problem', style: TextStyle(fontWeight: FontWeight.w600)),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanScreen())),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  Future<void> _confirmDelete(BuildContext context, Child c) async {
    final provider = context.read<ChildrenProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${c.name}?'),
        content: const Text('Their history of helped problems will also be deleted. This cannot be undone.'),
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
        await provider.delete(c.id);
      } catch (_) {
        messenger.showSnackBar(const SnackBar(content: Text('Could not delete. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kids = context.watch<ChildrenProvider>();
    final first = context.select<ProfileProvider, String>((p) => p.firstName);
    final uidKnown = context.select<AuthProvider, bool>((a) => a.user != null);

    Widget body;
    if (!uidKnown || kids.loading) {
      body = const LoadingView();
    } else if (kids.error != null) {
      body = ErrorView(message: kids.error!, onRetry: kids.retry);
    } else if (kids.children.isEmpty) {
      body = EmptyView(
        icon: Icons.child_care,
        title: 'Add your first child',
        message: 'Add a child so you can keep a history of the homework you help with.',
        actionLabel: 'Add child',
        onAction: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChildFormScreen())),
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          for (final c in kids.children)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => HistoryScreen(childId: c.id))),
                child: Row(children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary,
                    child: Text(c.name.isEmpty ? '?' : c.name[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      Text('Grade ${c.grade}  -  tap to see history', style: const TextStyle(color: AppColors.muted)),
                    ]),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ChildFormScreen(child: c)));
                      } else {
                        _confirmDelete(context, c);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ]),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChildFormScreen())),
            icon: const Icon(Icons.add),
            label: const Text('Add child'),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(first.isEmpty ? 'Muraho!' : 'Muraho, $first'),
      ),
      body: body,
    );
  }
}
