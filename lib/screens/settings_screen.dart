import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../utils/validators.dart';
import 'admin_flags_screen.dart';
import 'eval_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context, ProfileProvider profile) async {
    final ctrl = TextEditingController(text: profile.name);
    final key = GlobalKey<FormState>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit name'),
        content: Form(
          key: key,
          child: TextFormField(controller: ctrl, validator: Validators.name, decoration: const InputDecoration(labelText: 'Your name')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await profile.setName(ctrl.text);
      } catch (_) {
        messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
      }
    }
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
        ],
      ),
    );
    if (ok == true) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final email = context.select<AuthProvider, String>((a) => a.user?.email ?? '');
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            child: Row(children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary,
                child: Text(profile.name.isEmpty ? '?' : profile.name[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 24)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(profile.name.isEmpty ? 'Parent' : profile.name,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text(email, style: const TextStyle(color: AppColors.muted)),
                ]),
              ),
              IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editName(context, profile)),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Explanation language', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const SizedBox(height: 4),
              const Text('The AI will explain in this language by default.', style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('English')),
                  ButtonSegment(value: 'rw', label: Text('Kinyarwanda')),
                ],
                selected: {profile.language},
                onSelectionChanged: (s) => profile.setLanguage(s.first),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: const Text(
              'Umufasha explains the method, never the final answer, so your child learns by doing.',
              style: TextStyle(fontSize: 15),
            ),
          ),
          if (profile.isAdmin) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminFlagsScreen())),
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Review flagged explanations'),
            ),
          ],
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EvalScreen())),
              icon: const Icon(Icons.science_outlined),
              label: const Text('AI safety test (debug only)'),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
          const SizedBox(height: 120),
        ],
      ),
    );
  }
}
