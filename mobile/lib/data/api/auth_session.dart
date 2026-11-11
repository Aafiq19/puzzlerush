class AuthSession {
  const AuthSession({
    required this.token,
    required this.username,
    this.recoveryEmail,
    this.recoveryEmailVerified = false,
  });

  final String token;
  final String username;
  final String? recoveryEmail;
  final bool recoveryEmailVerified;
}
