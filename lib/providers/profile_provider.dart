import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/db_service.dart';

/// The signed-in parent's profile: name, explanation language, role.
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._db);
  final DbService _db;
  StreamSubscription<Map<String, dynamic>>? _sub;
  String? _uid;

  String name = '';
  String language = 'en'; // 'en' or 'rw'
  String role = 'parent';
  bool loading = false;
  String? error;
  bool get isAdmin => role == 'admin';
  String get firstName => name.trim().isEmpty ? '' : name.trim().split(' ').first;

  void bind(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    _sub = null;
    name = '';
    language = 'en';
    role = 'parent';
    error = null;
    loading = uid != null;
    if (uid != null) {
      _sub = _db.userStream(uid).listen((m) {
        name = (m['name'] ?? '').toString();
        language = (m['language'] ?? 'en').toString();
        role = (m['role'] ?? 'parent').toString();
        loading = false;
        error = null;
        notifyListeners();
      }, onError: (_) {
        error = 'Could not load your profile.';
        loading = false;
        notifyListeners();
      });
    }
    scheduleMicrotask(notifyListeners);
  }

  Future<void> setLanguage(String code) async {
    if (_uid == null) return;
    await _db.updateUser(_uid!, {'language': code});
  }

  Future<void> setName(String newName) async {
    if (_uid == null) return;
    await _db.updateUser(_uid!, {'name': newName.trim()});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
