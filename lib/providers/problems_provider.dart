import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/db_service.dart';

/// Live history of helped problems for one child.
class ProblemsProvider extends ChangeNotifier {
  ProblemsProvider(this._db);
  final DbService _db;
  StreamSubscription<List<Problem>>? _sub;
  String? _uid, _childId;

  List<Problem> problems = [];
  bool loading = false;
  String? error;

  List<Problem> filtered(String? subject) =>
      subject == null ? problems : problems.where((p) => p.subject == subject).toList();

  void watch(String uid, String childId) {
    _uid = uid;
    _childId = childId;
    _listen();
    notifyListeners();
  }

  void retry() {
    if (_uid == null || _childId == null) return;
    _listen();
    notifyListeners();
  }

  void _listen() {
    _sub?.cancel();
    problems = [];
    error = null;
    loading = true;
    _sub = _db.problemsStream(_uid!, _childId!).listen((list) {
      problems = list;
      loading = false;
      error = null;
      notifyListeners();
    }, onError: (_) {
      error = 'Could not load the history. Check your internet connection.';
      loading = false;
      notifyListeners();
    });
  }

  Future<void> delete(String problemId) => _db.deleteProblem(problemId);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
