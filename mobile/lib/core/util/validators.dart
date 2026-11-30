class Validators {
  // Phone number validation (Zimbabwe format: +263 7X XXX XXXX)
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }

    // Remove spaces and country code for validation
    String cleaned = value.replaceAll(RegExp(r'[\s\-\+]'), '');

    // Check if starts with 263 (country code) or 07
    if (cleaned.startsWith('263')) {
      cleaned = cleaned.substring(3);
    }

    if (!cleaned.startsWith('07')) {
      return 'Phone number must start with 07';
    }

    if (cleaned.length != 10) {
      return 'Phone number must be 10 digits (07XXXXXXXX)';
    }

    return null;
  }

  // National ID validation (Zimbabwe format: XX-XXXXXXX-X-XX)
  static String? validateNationalId(String? value) {
    if (value == null || value.isEmpty) {
      return 'National ID is required';
    }

    // Remove dashes
    String cleaned = value.replaceAll('-', '');

    if (cleaned.length != 11) {
      return 'Invalid National ID format (should be 11 digits)';
    }

    if (!RegExp(r'^\d{11}$').hasMatch(cleaned)) {
      return 'National ID must contain only numbers';
    }

    return null;
  }

  // Name validation
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }

    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }

    if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(value)) {
      return 'Name can only contain letters and spaces';
    }

    return null;
  }

  // Password validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 8) {
      return 'Password must be at least 8 characters';
    }

    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Password must contain at least one uppercase letter';
    }

    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Password must contain at least one lowercase letter';
    }

    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Password must contain at least one number';
    }

    return null;
  }

  // Confirm password validation
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password) {
      return 'Passwords do not match';
    }

    return null;
  }

  // Date of birth validation
  static String? validateDateOfBirth(DateTime? value) {
    if (value == null) {
      return 'Date of birth is required';
    }

    final age = DateTime.now().year - value.year;

    if (age < 18) {
      return 'You must be at least 18 years old';
    }

    if (age > 100) {
      return 'Please enter a valid date of birth';
    }

    return null;
  }

  // Dropdown validation
  static String? validateDropdown(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }
}
