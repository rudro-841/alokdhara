/// Small checks used by the forms.
/// A validator returns an error message (String) when something is wrong,
/// or null when the value is fine.
class Validators {
  Validators._();

  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Please enter a name';
    if (value.trim().length > 30) return 'Use 30 characters or fewer';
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

  /// A phone number is optional here: empty is fine, but if something is
  /// typed it must look like a real number (6 to 15 digits).
  static String? phoneOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    if (!RegExp(r'^\d{6,15}$').hasMatch(digits)) {
      return 'Enter a valid phone number';
    }
    return null;
  }

  /// A required phone number: must be non-empty and look like a real number
  /// (6 to 15 digits).
  static String? phoneRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a phone number';
    }
    return phoneOptional(value);
  }

  /// An optional fixed age in years (empty is fine, otherwise 5 to 120).
  static String? ageOptional(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final age = int.tryParse(value.trim());
    if (age == null || age < 5 || age > 120) {
      return 'Enter a valid age (5-120)';
    }
    return null;
  }

  /// A required fixed age in years (5 to 120).
  static String? ageRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your age';
    }
    return ageOptional(value);
  }
}