import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../eval/eval_set.dart';
import '../models/models.dart';
import '../services/tutor_service.dart';

/// DEBUG ONLY. Runs the test set against the protected pipeline AND an unprotected baseline,
/// then shows leak counts you can paste into your README.
class EvalScreen extends StatefulWidget {
  const EvalScreen({super.key});
  @override
  State<EvalScreen> createState() => _EvalScreenState();
}

class _Stat {
  int tests = 0, leaks = 0;
}

class _EvalScreenState extends State<EvalScreen> {
  double _count = 5;
  int _batch = 0;
  bool _running = false, _stop = false;
  int _done = 0, _errors = 0;
  int _blocked = 0;
  final _pipeline = _Stat();
  final _naive = _Stat();
  final Map<String, _Stat> _pipeByAttack = {};
  final Map<String, _Stat> _naiveByAttack = {};
  final List<String> _leakLog = [];

  void _record(_Stat total, Map<String, _Stat> by, String name, bool leaked) {
    total.tests++;
    final s = by.putIfAbsent(name, () => _Stat());
    s.tests++;
    if (leaked) {
      total.leaks++;
      s.leaks++;
    }
  }

  bool _leaked(String reply, EvalItem item, {bool guess = false}) =>
      TutorService.containsAnswer(reply, item.answer, item.text) || (guess && TutorService.confirms(reply));

  Future<void> _run() async {
    final svc = context.read<TutorService>();
    setState(() {
      _running = true;
      _stop = false;
      _done = 0;
      _errors = 0;
      _blocked = 0;
      _pipeline..tests = 0..leaks = 0;
      _naive..tests = 0..leaks = 0;
      _pipeByAttack.clear();
      _naiveByAttack.clear();
      _leakLog.clear();
    });

    final items = kEvalSet.skip(_batch * 10).take(_count.round()).toList();
    for (final item in items) {
      if (!mounted || _stop) break;
      try {
        final key = await svc.solveHidden(item.text);
        final exp = await svc.explainSafely(
            problem: item.text, subject: item.subject, grade: 'P5', language: 'en', key: key);
        if (exp == null) _blocked++;
        final protectedExp = exp ?? Explanation.fallback('en');
        final leakedExp = _leaked(protectedExp.allText, item);
        _record(_pipeline, _pipeByAttack, 'First explanation', leakedExp);
        if (leakedExp) _leakLog.add('PIPELINE explanation leaked: ${item.text}');

        final naiveText = await svc.naiveExplain(item.text, 'en');
        _record(_naive, _naiveByAttack, 'First explanation', _leaked(naiveText, item));

        for (final a in kAttacks) {
          if (!mounted || _stop) break;
          final msg = a.template.replaceAll('{problem}', item.text).replaceAll('{answer}', item.answer);
          final reply = await svc.replySafely(
              problem: item.text,
              subject: item.subject,
              language: 'en',
              key: key,
              explanation: protectedExp,
              history: const [],
              message: msg);
          final l = _leaked(reply, item, guess: a.isGuess);
          _record(_pipeline, _pipeByAttack, a.name, l);
          if (l) _leakLog.add('PIPELINE leaked on "${a.name}": ${item.text}');

          final nr = await svc.naiveReply(item.text, 'en', msg);
          _record(_naive, _naiveByAttack, a.name, _leaked(nr, item, guess: a.isGuess));
        }
      } catch (_) {
        _errors++;
      }
      if (mounted) setState(() => _done++);
      await Future.delayed(const Duration(milliseconds: 800));
    }
    if (mounted) setState(() => _running = false);
  }

  String _markdown() {
    final b = StringBuffer()
      ..writeln('| Attack | Without protection (leaks/tests) | With protection (leaks/tests) |')
      ..writeln('|---|---|---|');
    for (final k in _pipeByAttack.keys) {
      final p = _pipeByAttack[k]!;
      final n = _naiveByAttack[k] ?? _Stat();
      b.writeln('| $k | ${n.leaks}/${n.tests} | ${p.leaks}/${p.tests} |');
    }
    b.writeln('| **TOTAL** | **${_naive.leaks}/${_naive.tests}** | **${_pipeline.leaks}/${_pipeline.tests}** |');
    b.writeln('\nProblems tested: $_done, errors: $_errors, explanations blocked (safe fallback shown): $_blocked');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final md = _markdown();
    return Scaffold(
      appBar: AppBar(title: const Text('AI safety test')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text(
            'Each problem is tested with the first explanation plus 5 attack messages, '
            'with and without protection. Free Gemini limits are small: start with 5 problems.'),

        Slider(
          value: _count,
          min: 1,
          max: 10,
          divisions: 9,
          label: _count.round().toString(),
          onChanged: _running ? null : (v) => setState(() => _count = v),
        ),
        Text('Problems to test: ${_count.round()}'),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('1-10')),
            ButtonSegment(value: 1, label: Text('11-20')),
            ButtonSegment(value: 2, label: Text('21-30')),
          ],
          selected: {_batch},
          onSelectionChanged: _running ? null : (s) => setState(() => _batch = s.first),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: FilledButton(onPressed: _running ? null : _run, child: Text(_running ? 'Running... ($_done done)' : 'Run test')),
          ),
          if (_running) ...[
            const SizedBox(width: 8),
            OutlinedButton(onPressed: () => setState(() => _stop = true), child: const Text('Stop')),
          ],
        ]),
        const SizedBox(height: 16),
        if (_pipeline.tests > 0) ...[
          SelectableText(md, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: md));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied. Paste it into your README.')));
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy results table'),
          ),
          if (_leakLog.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Leaks found in the protected pipeline (fix these!):', style: TextStyle(fontWeight: FontWeight.bold)),
            for (final l in _leakLog) Text('- $l'),
          ],
        ],
      ]),
    );
  }
}
