final usernamePattern = RegExp(r'^[A-Za-z0-9_]{3,32}$');

String? validateUsername(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) {
    return 'Enter a username.';
  }
  if (!usernamePattern.hasMatch(trimmed)) {
    return 'Use 3–32 letters, digits, or underscores.';
  }
  return null;
}

String? validatePassword(String value) {
  if (value.length < 8) {
    return 'Password must be at least 8 characters.';
  }
  if (value.length > 72) {
    return 'Password must be at most 72 characters.';
  }
  return null;
}
