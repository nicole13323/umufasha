class Validators {
  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? name(String? v) {
    final e = required(v, 'Name');
    if (e != null) return e;
    if (v!.trim().length < 2) return 'Name must be at least 2 letters';
    if (v.trim().length > 60) return 'Name is too long (max 60)';
    return null;
  }

  static final RegExp _email = RegExp(r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$');

  static String? email(String? v) {
    final e = required(v, 'Email');
    if (e != null) return e;
    if (!_email.hasMatch(v!.trim())) return 'Enter a valid email, like name@example.com';
    return null;
  }

  static String? password(String? v) {
    final e = required(v, 'Password');
    if (e != null) return e;
    if (v!.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? Function(String?) confirm(String Function() original) => (v) {
        final e = required(v, 'Please confirm your password');
        if (e != null) return e;
        if (v != original()) return 'Passwords do not match';
        return null;
      };

  static String? problemText(String? v) {
    final e = required(v, 'The problem text');
    if (e != null) return e;
    if (v!.trim().length < 5) return 'Write at least 5 characters';
    if (v.trim().length > 1000) return 'Too long (max 1000 characters)';
    return null;
  }
}
