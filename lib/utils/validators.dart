/// Shared validation utilities to avoid code duplication

class Validators {
  /// Validates email format
  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(email)) return 'Enter a valid email';
    return null;
  }

  /// Validates password strength
  static String? password(String? value, {int minLength = 6}) {
    final pass = value ?? '';
    if (pass.isEmpty) return 'Password is required';
    if (pass.length < minLength) {
      return 'Password must be at least $minLength characters';
    }
    return null;
  }

  /// Validates that passwords match
  static String? confirmPassword(String? value, String? originalPassword) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != originalPassword) return 'Passwords do not match';
    return null;
  }

  /// Validates required field
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validates number
  static String? number(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final num = double.tryParse(value.trim());
    if (num == null) return 'Enter a valid number';
    return null;
  }

  /// Validates positive number
  static String? positiveNumber(
    String? value, {
    String fieldName = 'This field',
  }) {
    final error = number(value, fieldName: fieldName);
    if (error != null) return error;
    final num = double.tryParse(value!.trim());
    if (num != null && num <= 0) {
      return '$fieldName must be greater than 0';
    }
    return null;
  }

  /// Validates phone number (basic)
  static String? phoneNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final cleaned = value.trim().replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.length < 10) {
      return 'Enter a valid phone number';
    }
    return null;
  }
}
