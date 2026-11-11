import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/state/auth_controller.dart';

void main() {
  test('GET /me keeps a valid restored session', () async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'tok');
    await store.write('username', 'aafiq');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        expect(request.url.path, '/me');
        expect(request.headers['Authorization'], 'Bearer tok');
        return http.Response(
          '{"id":"11111111-1111-1111-1111-111111111111","username":"aafiq"}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    await auth.verifyRestoredSession();
    expect(auth.isSignedIn, isTrue);
    expect(auth.reauthRequired, isFalse);
  });

  test('GET /me 401 clears the session and asks to reauth', () async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'expired');
    await store.write('username', 'aafiq');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response('{"detail":"Invalid token"}', 401);
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    await auth.verifyRestoredSession();
    expect(auth.isSignedIn, isFalse);
    expect(auth.reauthRequired, isTrue);
    expect(await store.read('jwt'), isNull);
  });

  test('login as B after logout replaces the stored username', () async {
    final store = MemoryTokenStore();
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        final body = request.body;
        if (body.contains('alice')) {
          return http.Response(
            '{"access_token":"a-tok","token_type":"bearer","username":"alice"}',
            200,
          );
        }
        return http.Response(
          '{"access_token":"b-tok","token_type":"bearer","username":"bob"}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    expect(await auth.signIn('alice', 'secret123'), isTrue);
    expect(auth.username, 'alice');
    await auth.signOut();
    expect(auth.isSignedIn, isFalse);
    expect(await store.read('username'), isNull);
    expect(await auth.signIn('bob', 'secret123'), isTrue);
    expect(auth.username, 'bob');
    expect(await store.read('username'), 'bob');
    expect(await store.read('jwt'), 'b-tok');
  });

  test('GET /me network failure keeps the stored token', () async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'tok');
    await store.write('username', 'aafiq');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        throw http.ClientException('offline');
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    await auth.verifyRestoredSession();
    expect(auth.isSignedIn, isTrue);
    expect(auth.reauthRequired, isFalse);
    expect(await store.read('jwt'), 'tok');
  });

  test('password reset does not replace the stored session', () async {
    final store = MemoryTokenStore();
    await store.write('jwt', 'existing');
    await store.write('username', 'aafiq');
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path == '/me') {
          return http.Response(
            '{"id":"11111111-1111-1111-1111-111111111111","username":"aafiq"}',
            200,
          );
        }
        expect(request.url.path, '/auth/reset-password');
        return http.Response(
          '{"message":"Password updated. Sign in with your new password."}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    await auth.load();
    final result = await auth.confirmPasswordReset(
      email: 'aafiq@example.com',
      code: 'reset-code-value-0123456789',
      password: 'newpassword1',
    );
    expect(result.ok, isTrue);
    expect(auth.username, 'aafiq');
    expect(await store.read('jwt'), 'existing');
    expect(await store.read('username'), 'aafiq');
  });

  test('login still stores only jwt and username', () async {
    final store = MemoryTokenStore();
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        return http.Response(
          '{"access_token":"tok","token_type":"bearer","username":"aafiq"}',
          200,
        );
      }),
    );
    final auth = AuthController(AuthRepository(api: api, store: store));
    expect(await auth.signIn('aafiq', 'secret123'), isTrue);
    expect(await store.read('jwt'), 'tok');
    expect(await store.read('username'), 'aafiq');
    expect(auth.recoveryEmail, isNull);
  });
}
