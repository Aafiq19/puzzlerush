import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/backend/auth_repository.dart';
import 'package:puzzlerush/data/backend/backend_api_client.dart';
import 'package:puzzlerush/data/backend/token_store.dart';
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
}
