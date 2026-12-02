import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/db_service.dart';
import '../services/tutor_service.dart';

/// Runs the AI explanation + follow-up conversation and keeps the live chat messages.
class TutorProvider extends ChangeNotifier {
  TutorProvider(this._db, this._svc);
  final DbService _db;
  final TutorService _svc;

  final Map<String, String> _keys = {}; // hidden answer keys, memory only, never saved
  final Set<String> _running = {};
  StreamSubscription<List<ChatMessage>>? _sub;
  String? _watching;

  List<ChatMessage> messages = [];
  bool sending = false;
  String? chatError;
  String? lastError;
  String? _retryText;
  List<ChatMessage> _retryHistory = [];

  // ---------- chat messages (live) ----------
  void watch(String problemId) {
    if (_watching == problemId) return;
    _sub?.cancel();
    _watching = problemId;
    messages = [];
    chatError = null;
    sending = false;
    _retryText = null;
    _sub = _db.messagesStream(problemId).listen((m) {
      messages = m;
      notifyListeners();
    }, onError: (_) {
      chatError = 'Could not load the conversation.';
      notifyListeners();
    });
    notifyListeners();
  }

  void unwatch() {
    _sub?.cancel();
    _sub = null;
    _watching = null;
    messages = [];
  }

  Future<String> _keyFor(Problem p) async => _keys[p.id] ??= await _svc.solveHidden(p.text);

  // ---------- first explanation ----------
  /// Saves the problem, starts the explanation in the background, returns the problem id.
  String createProblem({
    required String uid,
    required Child child,
    required String subject,
    required String text,
    required String language,
  }) {
    final id = _db.addProblem(
        uid: uid, childId: child.id, grade: child.grade, subject: subject, text: text.trim(), language: language);
    final p = Problem(
        id: id,
        parentId: uid,
        childId: child.id,
        grade: child.grade,
        subject: subject,
        text: text.trim(),
        language: language,
        status: 'pending');
    unawaited(generate(p));
    return id;
  }

  Future<void> generate(Problem p) async {
    if (_running.contains(p.id)) return;
    _running.add(p.id);
    try {
      await _db.updateProblem(p.id, {'status': 'pending'});
      final key = await _keyFor(p);
      final e = await _svc.explainSafely(
          problem: p.text, subject: p.subject, grade: p.grade, language: p.language, key: key);
      await _db.updateProblem(p.id, {
        'status': 'ready',
        'explanation': (e ?? Explanation.fallback(p.language)).toMap(),
        'blocked': e == null,
      });
    }       catch (e, st) {
  debugPrint('GENERATE ERROR: $e\n$st');
  final raw = e.toString();
  lastError = (raw.contains('500') || raw.contains('503') || raw.contains('high demand') || raw.contains('429'))
      ? 'The AI is busy right now. Please wait a moment and tap Retry.'
      : (raw.length > 300 ? raw.substring(0, 300) : raw);
  await _db.updateProblem(p.id, {'status': 'failed'});
  notifyListeners();
} finally {
      _running.remove(p.id);
    }
  }

  // ---------- follow-up conversation ----------
  Future<void> send(Problem p, String text) async {
    final clean = text.trim();
    if (clean.isEmpty || sending || p.explanation == null) return;
    chatError = null;
    sending = true;
    _retryHistory = List<ChatMessage>.of(messages);
    _retryText = clean;
    notifyListeners();
    try {
      await _db.addMessage(p.id, 'parent', clean);
    } catch (_) {
      chatError = 'Could not send your message. Try again.';
      sending = false;
      _retryText = null;
      notifyListeners();
      return;
    }
    await _answer(p);
  }

  Future<void> retry(Problem p) async {
    if (_retryText == null || sending) return;
    chatError = null;
    sending = true;
    notifyListeners();
    await _answer(p);
  }

  Future<void> _answer(Problem p) async {
    try {
      final key = await _keyFor(p);
      final reply = await _svc.replySafely(
        problem: p.text,
        subject: p.subject,
        language: p.language,
        key: key,
        explanation: p.explanation!,
        history: _retryHistory,
        message: _retryText!,
      );
      await _db.addMessage(p.id, 'ai', reply);
      _retryText = null;
    } catch (_) {
      chatError = 'Could not get a reply. Check your internet and tap Retry.';
    }
    sending = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
