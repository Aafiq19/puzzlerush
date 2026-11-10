import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/data/db.dart';
import 'package:puzzlerush/data/fish/fish_api_client.dart';
import 'package:puzzlerush/data/fish/fish_puzzle.dart';
import 'package:puzzlerush/data/fish/rescue_cache_dao.dart';
import 'package:puzzlerush/data/fish/rescue_puzzle_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

String fixtureBody() =>
    File('test/fixtures/fish/valid_puzzle.json').readAsStringSync();

FishPuzzle fixturePuzzle({int extra = 0}) {
  final json = jsonDecode(fixtureBody()) as Map<String, dynamic>;
  final bytes = Uint8List.fromList([
    ...base64.decode(json['question'] as String),
    extra,
  ]);
  return FishPuzzle(imageBytes: bytes, fish: extra, chest: 1);
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('stores at most three unused puzzles and consumes each once', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = RescueCacheDao(db);
    await cache.store(fixturePuzzle(extra: 1));
    await cache.store(fixturePuzzle(extra: 2));
    await cache.store(fixturePuzzle(extra: 3));
    await cache.store(fixturePuzzle(extra: 4));
    expect(await cache.count(), 3);

    final first = await cache.takeOldest();
    expect(first!.fish, 1);
    expect(await cache.count(), 2);
    expect((await cache.takeOldest())!.fish, 2);
    expect((await cache.takeOldest())!.fish, 3);
    expect(await cache.takeOldest(), isNull);
  });

  test('takePuzzle uses the network first and falls back to cache', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final cache = RescueCacheDao(db);
    await cache.store(fixturePuzzle(extra: 9));

    final live = RescuePuzzleRepository(
      cache: cache,
      client: FishApiClient(
        httpClient: MockClient((_) async => http.Response(fixtureBody(), 200)),
      ),
    );
    final fromNetwork = await live.takePuzzle();
    expect(fromNetwork.fish, 6);
    expect(await cache.count(), 1);

    final offline = RescuePuzzleRepository(
      cache: cache,
      client: FishApiClient(
        httpClient: MockClient((_) async {
          throw http.ClientException('offline');
        }),
      ),
    );
    final fromCache = await offline.takePuzzle();
    expect(fromCache.fish, 9);
    expect(await cache.count(), 0);

    await expectLater(offline.takePuzzle(), throwsA(isA<Exception>()));
  });
}
