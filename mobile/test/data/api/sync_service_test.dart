import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/api/auth_repository.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/data/api/pending_sync_repository.dart';
import 'package:puzzlerush/data/api/sync_service.dart';
import 'package:puzzlerush/data/api/token_store.dart';
import 'package:puzzlerush/data/db.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

GameResult _run({
  required String id,
  GameModeId mode = GameModeId.survival,
  int score = 100,
  int correct = 1,
  String ownerKey = OwnerKeys.guest,
}) {
  return GameResult(
    id: id,
    mode: mode,
    score: score,
    correct: correct,
    attempted: correct,
    bestCombo: correct,
    endedAt: DateTime.utc(2026, 1, 1),
    ownerKey: ownerKey,
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late Database db;
  late PendingSyncRepository pending;
  late AuthRepository auth;
  late MemoryTokenStore store;

  setUp(() async {
    db = await openAppDatabase(path: inMemoryDatabasePath);
    pending = PendingSyncRepository(db);
    store = MemoryTokenStore();
  });

  tearDown(() async {
    await db.close();
  });

  AuthRepository signedIn(BackendApiClient api) {
    auth = AuthRepository(api: api, store: store);
    return auth;
  }

  test('guests never queue a run', () async {
    final api = BackendApiClient(
      httpClient: MockClient((_) async => fail('network should not be used')),
    );
    final sync = SyncService(pending: pending, api: api, auth: signedIn(api));
    await sync.onGameOver(_run(id: '11111111-1111-4111-8111-111111111111'));
    expect(await pending.pending(), isEmpty);
  });

  test(
    'guest-owned runs are never queued even when a session exists',
    () async {
      final api = BackendApiClient(
        httpClient: MockClient((_) async => fail('network should not be used')),
      );
      await store.write('jwt', 'token');
      await store.write('username', 'aafiq');
      final sync = SyncService(pending: pending, api: api, auth: signedIn(api));
      await sync.onGameOver(_run(id: '11111111-1111-4111-8111-111111111110'));
      expect(await pending.pending(), isEmpty);
    },
  );

  test(
    'a signed-in run uploads once and a duplicate response deletes the row',
    () async {
      var posts = 0;
      final api = BackendApiClient(
        httpClient: MockClient((request) async {
          expect(request.url.path, '/results');
          posts += 1;
          return http.Response(
            '{"id":"srv","client_run_id":"${request.body.contains('11111111') ? '11111111-1111-4111-8111-111111111111' : ''}","mode":"survival","score":100,"correct":1,"attempted":1,"best_combo":1,"rescue_used":false}',
            200,
          );
        }),
      );
      final repo = signedIn(api);
      await store.write('jwt', 'token');
      await store.write('username', 'aafiq');
      final sync = SyncService(pending: pending, api: api, auth: repo);
      final result = _run(
        id: '11111111-1111-4111-8111-111111111111',
        ownerKey: OwnerKeys.account('aafiq'),
      );
      await sync.onGameOver(result);
      await sync.onGameOver(result);
      expect(posts, 2);
      expect(await pending.pending(), isEmpty);
    },
  );

  test(
    '422 is not retried; 401 prompts sign-in; network bumps attempts',
    () async {
      final rejectedApi = BackendApiClient(
        httpClient: MockClient(
          (_) async => http.Response('{"detail":"nope"}', 422),
        ),
      );
      await store.write('jwt', 'token');
      await store.write('username', 'aafiq');
      var rejectedAuth = signedIn(rejectedApi);
      final rejectedSync = SyncService(
        pending: pending,
        api: rejectedApi,
        auth: rejectedAuth,
      );
      await rejectedSync.onGameOver(
        _run(
          id: '22222222-2222-4222-8222-222222222222',
          score: 99999,
          correct: 1,
          ownerKey: OwnerKeys.account('aafiq'),
        ),
      );
      expect(await pending.pending(), isEmpty);

      var unauthorized = false;
      final unauthApi = BackendApiClient(
        httpClient: MockClient((_) async => http.Response('nope', 401)),
      );
      store = MemoryTokenStore();
      await store.write('jwt', 'expired');
      await store.write('username', 'aafiq');
      final unauthAuth = signedIn(unauthApi);
      final unauthSync = SyncService(
        pending: pending,
        api: unauthApi,
        auth: unauthAuth,
        onUnauthorized: () => unauthorized = true,
      );
      await unauthSync.onGameOver(
        _run(
          id: '33333333-3333-4333-8333-333333333333',
          ownerKey: OwnerKeys.account('aafiq'),
        ),
      );
      expect(unauthorized, isTrue);
      expect(await unauthAuth.readSession(), isNull);
      expect(await pending.pending(), hasLength(1));

      final offlineApi = BackendApiClient(
        httpClient: MockClient((_) async {
          throw http.ClientException('offline');
        }),
      );
      store = MemoryTokenStore();
      await store.write('jwt', 'token');
      await store.write('username', 'aafiq');
      final offlineSync = SyncService(
        pending: pending,
        api: offlineApi,
        auth: signedIn(offlineApi),
      );
      await offlineSync.flush();
      final rows = await db.query(
        'pending_sync',
        where: 'client_run_id = ?',
        whereArgs: ['33333333-3333-4333-8333-333333333333'],
      );
      expect(rows.single['attempts'], 1);
      expect(rows.single['status'], pendingStatus);
    },
  );

  test('Practice runs are never queued', () async {
    final api = BackendApiClient(
      httpClient: MockClient((_) async => fail('should not upload practice')),
    );
    await store.write('jwt', 'token');
    await store.write('username', 'aafiq');
    final sync = SyncService(pending: pending, api: api, auth: signedIn(api));
    await sync.onGameOver(
      _run(
        id: '44444444-4444-4444-8444-444444444444',
        mode: GameModeId.practice,
        ownerKey: OwnerKeys.account('aafiq'),
      ),
    );
    expect(await pending.pending(), isEmpty);
  });

  test('flush only uploads pending rows for the active account', () async {
    final uploaded = <String>[];
    final api = BackendApiClient(
      httpClient: MockClient((request) async {
        uploaded.add(request.headers['Authorization'] ?? '');
        return http.Response(
          '{"id":"srv","client_run_id":"55555555-5555-4555-8555-555555555555","mode":"survival","score":100,"correct":1,"attempted":1,"best_combo":1,"rescue_used":false}',
          200,
        );
      }),
    );
    await pending.enqueue(
      _run(
        id: '55555555-5555-4555-8555-555555555555',
        ownerKey: OwnerKeys.account('alice'),
      ),
    );
    await pending.enqueue(
      _run(
        id: '66666666-6666-4666-8666-666666666666',
        ownerKey: OwnerKeys.account('bob'),
      ),
    );
    await pending.enqueue(
      _run(
        id: '77777777-7777-4777-8777-777777777777',
        ownerKey: OwnerKeys.guest,
      ),
    );

    await store.write('jwt', 'bob-token');
    await store.write('username', 'bob');
    final sync = SyncService(pending: pending, api: api, auth: signedIn(api));
    await sync.flush();

    expect(uploaded, ['Bearer bob-token']);
    expect(
      await pending.pending(ownerKey: OwnerKeys.account('alice')),
      hasLength(1),
    );
    expect(await pending.pending(ownerKey: OwnerKeys.guest), hasLength(1));
    expect(await pending.pending(ownerKey: OwnerKeys.account('bob')), isEmpty);

    final bobRow = await db.query(
      'pending_sync',
      where: 'client_run_id = ?',
      whereArgs: ['66666666-6666-4666-8666-666666666666'],
    );
    expect(bobRow, isEmpty);
    final aliceRow = await db.query(
      'pending_sync',
      where: 'client_run_id = ?',
      whereArgs: ['55555555-5555-4555-8555-555555555555'],
    );
    expect(aliceRow.single['owner_key'], OwnerKeys.account('alice'));
    expect(aliceRow.single['status'], pendingStatus);
  });

  test(
    'a blocked flush does not upload and discard keeps guest rows',
    () async {
      var posts = 0;
      final api = BackendApiClient(
        httpClient: MockClient((request) async {
          posts += 1;
          return http.Response('{}', 200);
        }),
      );
      await store.write('jwt', 'token');
      await store.write('username', 'aafiq');
      final sync = SyncService(pending: pending, api: api, auth: signedIn(api));
      await pending.enqueue(
        _run(
          id: '88888888-8888-4888-8888-888888888888',
          ownerKey: OwnerKeys.account('aafiq'),
        ),
      );
      await pending.enqueue(
        _run(
          id: '99999999-9999-4999-8999-999999999999',
          ownerKey: OwnerKeys.guest,
        ),
      );
      await sync.blockFlush();
      await sync.flush();
      expect(posts, 0);
      await sync.discardOwner(OwnerKeys.account('aafiq'));
      expect(
        await pending.pending(ownerKey: OwnerKeys.account('aafiq')),
        isEmpty,
      );
      expect(await pending.pending(ownerKey: OwnerKeys.guest), hasLength(1));
    },
  );
}
