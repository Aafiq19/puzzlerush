import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api/auth_repository.dart';
import '../data/api/auth_session.dart';
import '../data/api/backend_api_error.dart';
import '../domain/owner_keys.dart';

class AuthCallResult {
  const AuthCallResult({required this.ok, this.message});

  final bool ok;
  final String? message;
}

class AuthController extends ChangeNotifier {
  AuthController(this._auth);

  final AuthRepository _auth;
  AuthSession? session;
  String? error;
  var busy = false;
  var reauthRequired = false;

  bool get isSignedIn => session != null;

  /// Authenticated username, never the local display-name nickname.
  String? get username => session?.username;

  String? get recoveryEmail => session?.recoveryEmail;

  bool get recoveryEmailVerified => session?.recoveryEmailVerified ?? false;

  String get accountLabel => username ?? 'Guest';

  String get ownerKey => OwnerKeys.fromUsername(username);

  Future<void> load() async {
    session = await _auth.readSession();
    notifyListeners();
    unawaited(verifyRestoredSession());
  }

  /// Confirms a disk session with GET /me. Network failures keep the token.
  Future<void> verifyRestoredSession() async {
    final current = session;
    if (current == null) {
      return;
    }
    try {
      session = await _auth.verifySession(current);
      reauthRequired = false;
    } on BackendApiError catch (e) {
      if (e.code == BackendApiErrorCode.unauthorized) {
        await _auth.clear();
        session = null;
        reauthRequired = true;
        error = 'Sign in again to upload results.';
      }
    }
    notifyListeners();
  }

  Future<bool> register(String username, String password, {String? email}) {
    return _authenticate(
      () => _auth.register(username, password, email: email),
    );
  }

  Future<bool> signIn(String username, String password) {
    return _authenticate(() => _auth.login(username, password));
  }

  Future<AuthCallResult> deleteAccount(String password) async {
    final current = session;
    if (current == null) {
      return const AuthCallResult(
        ok: false,
        message: 'Sign in to delete this account.',
      );
    }
    busy = true;
    notifyListeners();
    try {
      await _auth.deleteAccount(token: current.token, password: password);
      return const AuthCallResult(ok: true);
    } on BackendApiError catch (error) {
      final message = error.code == BackendApiErrorCode.network
          ? 'Could not reach the server.'
          : error.statusCode == 401
          ? 'Incorrect password.'
          : 'Could not delete the account. Try again.';
      return AuthCallResult(ok: false, message: message);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _auth.clear();
    session = null;
    reauthRequired = false;
    error = null;
    notifyListeners();
  }

  Future<AuthCallResult> requestPasswordReset(String email) {
    return _recovery(
      () => _auth.requestPasswordReset(email),
      sent: _resetSent,
      failure: 'Try again later.',
    );
  }

  Future<AuthCallResult> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
  }) {
    return _recovery(
      () => _auth.confirmPasswordReset(
        email: email,
        code: code,
        password: password,
      ),
      sent: _resetDone,
      failure: _resetInvalid,
    );
  }

  Future<AuthCallResult> requestEmailVerification(String email) {
    return _withSession(
      (token) => _auth.requestEmailVerification(token: token, email: email),
      sent: _verifySent,
    );
  }

  Future<AuthCallResult> addRecoveryEmail(String email) {
    return _withSession(
      (token) => _auth.addRecoveryEmail(token: token, email: email),
      sent: _verifySent,
    );
  }

  Future<AuthCallResult> verifyEmail({
    required String email,
    required String code,
  }) async {
    final current = session;
    if (current == null) {
      return const AuthCallResult(
        ok: false,
        message: 'Sign in to verify a recovery email.',
      );
    }
    busy = true;
    notifyListeners();
    try {
      session = await _auth.verifyEmail(
        token: current.token,
        email: email,
        code: code,
      );
      return const AuthCallResult(
        ok: true,
        message: 'Verification code confirmed.',
      );
    } on BackendApiError catch (e) {
      return AuthCallResult(ok: false, message: _verificationFailure(e));
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void handleUnauthorized() {
    session = null;
    reauthRequired = true;
    error = 'Sign in again to upload results.';
    notifyListeners();
  }

  Future<bool> _authenticate(Future<AuthSession> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      session = await action();
      reauthRequired = false;
      return true;
    } on BackendApiError catch (e) {
      error = switch (e.code) {
        BackendApiErrorCode.conflict =>
          e.message.toLowerCase().contains('email')
              ? "That email can't be used."
              : 'That username is already taken.',
        BackendApiErrorCode.unauthorized => 'Invalid username or password.',
        BackendApiErrorCode.network => 'Could not reach the server.',
        _ => 'Could not sign in.',
      };
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<AuthCallResult> _recovery(
    Future<void> Function() action, {
    required String sent,
    String failure = 'Could not reach the server.',
  }) async {
    busy = true;
    notifyListeners();
    try {
      await action();
      return AuthCallResult(ok: true, message: sent);
    } on BackendApiError catch (e) {
      final message = switch (e.code) {
        BackendApiErrorCode.network => 'Could not reach the server.',
        BackendApiErrorCode.conflict
            when e.message.toLowerCase().contains('email') =>
          "That email can't be used.",
        _ when e.statusCode == 429 => 'Try again later.',
        _ => failure,
      };
      return AuthCallResult(ok: false, message: message);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<AuthCallResult> _withSession(
    Future<void> Function(String token) action, {
    required String sent,
  }) async {
    final current = session;
    if (current == null) {
      return const AuthCallResult(
        ok: false,
        message: 'Sign in to add a recovery email.',
      );
    }
    return _recovery(
      () => action(current.token),
      sent: sent,
      failure: _verifyFailed,
    );
  }

  String _verificationFailure(BackendApiError error) {
    if (error.code == BackendApiErrorCode.network) {
      return 'Could not reach the server.';
    }
    if (error.message.toLowerCase().contains('email')) {
      return "That email can't be used.";
    }
    return 'That verification code is invalid or has expired.';
  }
}

const _resetSent =
    'If an account exists for that email, a reset code has been sent.';
const _resetDone = 'Password updated. Sign in with your new password.';
const _resetInvalid = 'That reset code is invalid or has expired.';
const _verifySent = 'A verification code has been sent.';
const _verifyFailed = 'Could not send the verification email. Try again.';
