class Validators {
  const Validators._();

  static String? email(
    String? value, {
    required String message,
    String? domainMessage,
  }) {
    if (value == null || value.trim().isEmpty) return message;
    final trimmed = value.trim();
    // Accept real-world addresses such as name+tag@example.store.
    final regex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
    if (!regex.hasMatch(trimmed)) return message;
    if (_isReservedDomain(trimmed)) return domainMessage ?? message;
    return null;
  }

  static bool _isReservedDomain(String email) {
    final domain = email.split('@').last.toLowerCase();
    return domain == 'test.com' ||
        domain == 'localhost' ||
        domain.endsWith('.test') ||
        domain.endsWith('.invalid') ||
        domain.endsWith('.example') ||
        domain == 'example.com' ||
        domain == 'example.net' ||
        domain == 'example.org';
  }

  static String? password(
    String? value, {
    required String message,
    int minLength = 6,
  }) {
    if (value == null || value.trim().length < minLength) return message;
    return null;
  }

  static String? required(String? value, {required String message}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? phone(String? value, {required String message}) {
    if (value == null || value.trim().length < 8) return message;
    return null;
  }
}
