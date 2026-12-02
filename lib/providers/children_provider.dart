import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/db_service.dart';

/// Live list of the signed-in parent's children.
class ChildrenProvider extends ChangeNotifier {
  ChildrenProvider(this._db);
  final DbService _db;
  StreamSubscription<List<Child>>? _sub;
  String? _uid;

  List<Child> children = [];
  bool loading = false;
  String? error;

  Child? byId(String id) {
    for (final c in children) {
      if (c.id == id) return c;
    }
    return null;
  }

  void bind(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _listen();
    scheduleMicrotask(notifyListeners);
  }

  void retry() {
    _listen();
    notifyListeners();
  }

  void _listen() {
    _sub?.cancel();
    _sub = null;
    children = [];
    error = null;
    if (_uid == null) {
      loading = false;
      return;
    }
    loading = true;
    _sub = _db.childrenStream(_uid!).listen((list) {
      children = list;
      loading = false;
      error = null;
      notifyListeners();
    }, onError: (_) {
      error = 'Could not load your children. Check your internet connection.';
      loading = false;
      notifyListeners();
    });
  }

  Future<void> add(String name, String grade) => _db.addChild(_uid!, name.trim(), grade);
  Future<void> update(String id, String name, String grade) => _db.updateChild(id, name.trim(), grade);
  Future<void> delete(String id) => _db.deleteChild(_uid!, id);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
