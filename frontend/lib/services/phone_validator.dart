class PhoneValidator {
  static final RegExp _allowedChars = RegExp(r'^[+]?[0-9(][0-9\s().-]{1,28}$');
  static final RegExp _nonDigits = RegExp(r'[^0-9]');
  static final RegExp _nonDialChars = RegExp(r'[^0-9+*#]');

  static String? validate(String? value, {bool required = true}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return required ? 'Phone number is required' : null;
    }
    if (!_allowedChars.hasMatch(trimmed)) {
      return 'Use digits, +, spaces, hyphens, or parentheses';
    }
    final digits = trimmed.replaceAll(_nonDigits, '');
    if (digits.length < 3 || digits.length > 15) {
      return 'Enter between 3 and 15 digits';
    }
    return null;
  }

  static String toDialable(String phoneNumber) {
    final cleaned = phoneNumber.trim().replaceAll(_nonDialChars, '');
    if (cleaned.startsWith('+')) {
      return '+${cleaned.substring(1).replaceAll('+', '')}';
    }
    return cleaned.replaceAll('+', '');
  }
}
