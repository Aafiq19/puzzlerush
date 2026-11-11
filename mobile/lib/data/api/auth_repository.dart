import 'auth_session.dart';
import 'backend_api_client.dart';
import 'token_store.dart';

const _tokenKey = 'jwt';
const _usernameKey = 'username';

class AuthRepository {
  AuthRepository({required BackendApiClient api, required TokenStore store})
    : _api = api,
      _store = store;

  final BackendApiClient _api;
  final TokenStore _store;

  Future<AuthSession?> readSession() async {
    final token = await _store.read(_tokenKey);
    final username = await _store.read(_usernameKey);
    if (token == null ||
        token.isEmpty ||
        username == null ||
        username.isEmpty) {
      return null;
    }
    return AuthSession(token: token, username: username);
  }

  Future<AuthSession> register(
    String username,
    String password, {
    String? email,
  }) async {
    final session = await _api.register(username, password, email: email);
    await _persist(session);
    return session;
  }

  Future<AuthSession> login(String username, String password) async {
    final session = await _api.login(username, password);
    await _persist(session);
    return session;
  }

  Future<AuthSession> verifySession(AuthSession current) async {
    final verified = await _api.me(token: current.token);
    await _persist(verified);
    return verified;
  }

  Future<void> requestPasswordReset(String email) {
    return _api.requestPasswordReset(email);
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
  }) {
    return _api.confirmPasswordReset(
      email: email,
      code: code,
      password: password,
    );
  }

  Future<void> requestEmailVerification({
    required String token,
    required String email,
  }) {
    return _api.requestEmailVerification(token: token, email: email);
  }

  Future<void> addRecoveryEmail({
    required String token,
    required String email,
  }) {
    return _api.addRecoveryEmail(token: token, email: email);
  }

  Future<AuthSession> verifyEmail({
    required String token,
    required String email,
    required String code,
  }) async {
    final session = await _api.verifyEmail(
      token: token,
      email: email,
      code: code,
    );
    await _persist(session);
    return session;
  }

  Future<void> deleteAccount({
    required String token,
    required String password,
  }) {
    return _api.deleteAccount(token: token, password: password);
  }

  Future<void> clear() async {
    await _store.delete(_tokenKey);
    await _store.delete(_usernameKey);
  }

  Future<void> _persist(AuthSession session) async {
    await _store.write(_tokenKey, session.token);
    await _store.write(_usernameKey, session.username);
  }
}
