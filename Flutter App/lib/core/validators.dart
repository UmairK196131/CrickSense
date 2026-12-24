/// Form validators. Each returns an error message, or null when the value is valid.
/// The same rules are enforced again by the backend.
class Validators {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? fullName(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your full name';
    if (v.length < 2) return 'Name must be at least 2 characters';
    if (v.length > 100) return 'Name is too long';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Please enter your email';
    if (!_emailPattern.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Please enter a password';
    if (v.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Include at least one letter and one number';
    if (v.length > 128) return 'Password is too long';
    return null;
  }

  static String? required(String? value, [String field = 'This field']) =>
      (value ?? '').trim().isEmpty ? '$field is required' : null;

  static String? Function(String?) confirm(String Function() original, [String message = 'Passwords do not match']) =>
      (value) => (value ?? '').isEmpty ? 'Please confirm the password' : (value != original() ? message : null);

  /// Optional number between [min] and [max]. [positive] rejects zero.
  static String? Function(String?) optionalNumber({required double min, required double max, bool positive = false, String unit = ''}) {
    return (value) {
      final v = (value ?? '').trim();
      if (v.isEmpty) return null;
      final number = double.tryParse(v);
      if (number == null) return 'Enter a number';
      if (positive && number <= 0) return 'Must be greater than 0';
      if (number < min || number > max) return 'Must be between ${_n(min)} and ${_n(max)}$unit';
      return null;
    };
  }

  static String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}
