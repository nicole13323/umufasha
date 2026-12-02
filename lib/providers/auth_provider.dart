import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../services/db_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._db) {
    _sub = _auth.authStateChanges().listen((u) {
      user = u;
      initializing = false;
      notifyListeners();
    });
  }

  final DbService _db;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<User?>? _sub;

  User? user;
  bool initializing = true;
  bool busy = false;
  String? error;

  void clearError() => error = null;

  Future<bool> signUp(String name, String email, String password) => _run(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
        await cred.user?.updateDisplayName(name);
        await _db.createUser(cred.user!.uid, name, email);
      });

  Future<bool> signIn(String email, String password) =>
      _run(() => _auth.signInWithEmailAndPassword(email: email, password: password));

  Future<bool> sendReset(String email) => _run(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> signOut() => _auth.signOut();

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      busy = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      error = _friendly(e);
    } catch (_) {
      error = 'Something went wrong. Check your internet and try again.';
    }
    busy = false;
    notifyListeners();
    return false;
  }

  String _friendly(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email already has an account. Try logging in.';
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please try again.';
      default:
        return 'Something went wrong (${e.code}). Please try again.';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
