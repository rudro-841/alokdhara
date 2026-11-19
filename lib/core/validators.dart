/// Small checks used by the forms.
/// A validator returns an error message (String) when something is wrong,
/// or null when the value is fine.
class Validators {
  Validators._();

  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? email(String? value) {
    if (value == null || !value.contains('@') || !value.contains('.')) {
      return 'Please enter a valid email';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 8) {
      return 'Use at least 8 characters';
    }
    return null;
  }
}
