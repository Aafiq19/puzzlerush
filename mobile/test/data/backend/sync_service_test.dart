import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/backend/auth_repository.dart';
import 'package:puzzlerush/data/backend/backend_api_client.dart';
import 'package:puzzlerush/data/backend/pending_sync_repository.dart';
import 'package:puzzlerush/data/backend/sync_service.dart';
import 'package:puzzlerush/data/backend/token_store.dart';
import 'package:puzzlerush/data/db.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

GameResult _run({
  required String id,
  GameModeId mode = GameModeId.survival,
  int score = 100,
  int correct = 1,
}) {
  return GameResult(
    id: id,
    mode: mode,
    score: score,
    correct: correct,
    attempted: correct,
    bestCombo: correct,
    endedAt: DateTime.utc(2026, 1, 1),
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
    final sync = SyncService(
      pending: pending,
      api: api,
      auth: signedIn(api),
    );
    await sync.onGameOver(
      _run(id: '11111111-1111-4111-8111-111111111111'),
    );
    expect(await pending.pending(), isEmpty);
  });

  test('a signed-in run uploads once and a duplicate response deletes the row', () async {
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
    final result = _run(id: '11111111-1111-4111-8111-111111111111');
    await sync.onGameOver(result);
    await sync.onGameOver(result);
    expect(posts, 2);
    expect(await pending.pending(), isEmpty);
  });

  test('422 is not retried; 401 prompts sign-in; network bumps attempts', () async {
    final rejectedApi = BackendApiClient(
      httpClient: MockClient((_) async => http.Response('{"detail":"nope"}', 422)),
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
      _run(id: '22222222-2222-4222-8222-222222222222', score: 99999, correct: 1),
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
      _run(id: '33333333-3333-4333-8333-333333333333'),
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
  });

  test('Practice runs are never queued', () async {
    final api = BackendApiClient(
      httpClient: MockClient((_) async => fail('should not upload practice')),
    );
    await store.write('jwt', 'token');
    await store.write('username', 'aafiq');
    final sync = SyncService(
      pending: pending,
      api: api,
      auth: signedIn(api),
    );
    await sync.onGameOver(
      _run(id: '44444444-4444-4444-8444-444444444444', mode: GameModeId.practice),
    );
    expect(await pending.pending(), isEmpty);
  });
}
