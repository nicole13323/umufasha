import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/tutor_provider.dart';
import '../services/db_service.dart';
import '../widgets/async_views.dart';

/// Live view of one problem: explanation + follow-up chat + flag buttons.
class ExplanationScreen extends StatefulWidget {
  const ExplanationScreen({super.key, required this.problemId});
  final String problemId;
  @override
  State<ExplanationScreen> createState() => _ExplanationScreenState();
}

class _ExplanationScreenState extends State<ExplanationScreen> {
  late final TutorProvider _tutor;
  late final Stream<Problem?> _stream;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  int _lastCount = 0;

  @override
  void initState() {
    super.initState();
    _tutor = context.read<TutorProvider>();
    _stream = context.read<DbService>().problemStream(widget.problemId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tutor.watch(widget.problemId));
  }

  @override
  void dispose() {
    _tutor.unwatch();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(Problem p, String text) {
    if (text.trim().isEmpty) return;
    _tutor.send(p, text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final tutor = context.watch<TutorProvider>();
    if (tutor.messages.length != _lastCount) {
      _lastCount = tutor.messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });
    }

    return StreamBuilder<Problem?>(
      stream: _stream,
      builder: (context, snap) {
        final p = snap.data;
        Widget body;
        if (snap.hasError) {
          body = ErrorView(message: 'Could not load this problem.', onRetry: () => setState(() {}));
        } else if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
          body = const LoadingView();
        } else if (p == null) {
          body = const EmptyView(icon: Icons.search_off, title: 'Problem not found', message: 'It may have been deleted.');
        } else {
          body = _content(context, p, tutor);
        }
        return Scaffold(appBar: AppBar(title: const Text('Homework help')), body: body);
      },
    );
  }

  Widget _content(BuildContext context, Problem p, TutorProvider tutor) {
    final ready = p.status == 'ready' && p.explanation != null;
    return Column(children: [
      Expanded(
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(16),
          children: [
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _SubjectTag(p.subject),
                const SizedBox(height: 8),
                Text(p.text, style: const TextStyle(fontSize: 17)),
              ]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(12)),
              child: const Row(children: [
                Icon(Icons.info_outline, color: Color(0xFF92400E)),
                SizedBox(width: 8),
                Expanded(child: Text('We explain the method, never the answer. Let your child find it!',
                    style: TextStyle(color: Color(0xFF92400E)))),
              ]),
            ),
            const SizedBox(height: 12),
            if (p.status == 'failed')
              SizedBox(
                height: 340,
                child: ErrorView(
                    message: 'Could not prepare the explanation.\n\n${tutor.lastError ?? 'Unknown error'}',
                    onRetry: () => _tutor.generate(p)),
              )
            else if (!ready)
              const SizedBox(height: 220, child: LoadingView(message: 'Preparing steps...'))
            else ...[
              _ExplanationCard(p.explanation!),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showFlagSheet(context, p),
                  icon: const Icon(Icons.thumb_down_alt_outlined),
                  label: const Text('Not helpful / wrong'),
                ),
              ),
              const Divider(),
              const Text('Ask a follow-up', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final q in const ['Explain simpler', 'Show a similar example', 'Why this step?'])
                  ActionChip(label: Text(q), onPressed: tutor.sending ? null : () => _send(p, q)),
              ]),
              const SizedBox(height: 12),
              for (final m in tutor.messages) _Bubble(message: m, onFlag: () => showFlagSheet(context, p, messageId: m.id)),
              if (tutor.sending)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Row(children: [
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 12),
                    Text('Thinking...'),
                  ]),
                ),
              if (tutor.chatError != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(children: [
                    Expanded(child: Text(tutor.chatError!, style: const TextStyle(color: AppColors.error))),
                    TextButton(onPressed: () => tutor.retry(p), child: const Text('Retry')),
                  ]),
                ),
            ],
          ],
        ),
      ),
      if (ready)
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: 500,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (t) => _send(p, t),
                  decoration: const InputDecoration(hintText: 'Ask a question...', counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: tutor.sending ? null : () => _send(p, _input.text),
                icon: const Icon(Icons.send),
              ),
            ]),
          ),
        ),
    ]);
  }
}

class _SubjectTag extends StatelessWidget {
  const _SubjectTag(this.subject);
  final String subject;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: subjectColor(subject), borderRadius: BorderRadius.circular(20)),
        child: Text(subject, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

class _ExplanationCard extends StatelessWidget {
  const _ExplanationCard(this.e);
  final Explanation e;
  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('The idea', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
        const SizedBox(height: 4),
        Text(e.concept, style: const TextStyle(fontSize: 17)),
        if (e.steps.isNotEmpty) const SizedBox(height: 16),
        for (var i = 0; i < e.steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(radius: 14, backgroundColor: AppColors.primary,
                  child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 13))),
              const SizedBox(width: 12),
              Expanded(child: Text(e.steps[i], style: const TextStyle(fontSize: 16))),
            ]),
          ),
        if (e.tip.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFEF9C3), borderRadius: BorderRadius.circular(12)),
            child: Text('Tip: ${e.tip}'),
          ),
        if (e.checkYourself.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFCCFBF1), borderRadius: BorderRadius.circular(12)),
            child: Text('Check yourself: ${e.checkYourself}'),
          ),
        ],
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.onFlag});
  final ChatMessage message;
  final VoidCallback onFlag;
  @override
  Widget build(BuildContext context) {
    final mine = message.isParent;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          decoration: BoxDecoration(
            color: mine ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(message.text, style: TextStyle(color: mine ? Colors.white : AppColors.text, fontSize: 16)),
        ),
        if (!mine)
          InkWell(
            onTap: onFlag,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.flag_outlined, size: 16, color: AppColors.muted),
                SizedBox(width: 4),
                Text('Report', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ]),
            ),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Flag bottom sheet
// ---------------------------------------------------------------------------
Future<void> showFlagSheet(BuildContext context, Problem p, {String? messageId}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _FlagSheet(problem: p, messageId: messageId),
  );
}

class _FlagSheet extends StatefulWidget {
  const _FlagSheet({required this.problem, this.messageId});
  final Problem problem;
  final String? messageId;
  @override
  State<_FlagSheet> createState() => _FlagSheetState();
}

class _FlagSheetState extends State<_FlagSheet> {
  static const _reasons = ['Wrong method', 'Too hard to follow', 'Language unclear', 'It gave the answer', 'Other'];
  String? _reason;
  final _note = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_reason == null) {
      setState(() => _error = 'Please choose what was wrong.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final db = context.read<DbService>();
    final uid = context.read<AuthProvider>().user!.uid;
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await db.addFlag(
        uid: uid,
        problemId: widget.problem.id,
        messageId: widget.messageId,
        reason: _reason!,
        note: _note.text.trim(),
      );
      nav.pop();
      messenger.showSnackBar(
        const SnackBar(content: Text('Thank you, we will review it.')),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not send. Check your internet and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          const Text('What was wrong?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final r in _reasons)
              ChoiceChip(label: Text(r), selected: _reason == r, onSelected: (_) => setState(() => _reason = r)),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 200,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Tell us more (optional)'),
          ),
          if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.error)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Submit'),
          ),
        ]),
      ),
    );
  }
}
