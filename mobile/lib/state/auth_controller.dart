import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/backend/auth_repository.dart';
import '../data/backend/auth_session.dart';
import '../data/backend/backend_api_error.dart';
import '../domain/owner_keys.dart';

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

  Future<bool> register(String username, String password) {
    return _authenticate(() => _auth.register(username, password));
  }

  Future<bool> signIn(String username, String password) {
    return _authenticate(() => _auth.login(username, password));
  }

  Future<void> signOut() async {
    await _auth.clear();
    session = null;
    reauthRequired = false;
    error = null;
    notifyListeners();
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
        BackendApiErrorCode.conflict => 'That username is already taken.',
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
}
