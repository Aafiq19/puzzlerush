import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:puzzlerush/data/db.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('fresh database creates v4 tables with owner_key', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);

    expect(await db.getVersion(), 4);
    final resultInfo = await db.rawQuery('PRAGMA table_info(game_results)');
    final pendingInfo = await db.rawQuery('PRAGMA table_info(pending_sync)');
    expect(resultInfo.any((row) => row['name'] == 'owner_key'), isTrue);
    expect(pendingInfo.any((row) => row['name'] == 'owner_key'), isTrue);
  });

  test(
    'v3 databases migrate without assigning history to a logged-in user',
    () async {
      final path = p.join(
        Directory.systemTemp.path,
        'puzzlerush_v3_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      addTearDown(() async {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      });

      final v3 = await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, version) async {
            await db.execute('''
            CREATE TABLE game_results (
              id TEXT PRIMARY KEY,
              mode TEXT NOT NULL,
              score INTEGER NOT NULL,
              correct INTEGER NOT NULL,
              attempted INTEGER NOT NULL,
              best_combo INTEGER NOT NULL,
              ended_at TEXT NOT NULL,
              rescue_used INTEGER NOT NULL DEFAULT 0
            )
          ''');
            await db.execute('''
            CREATE TABLE local_profile (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
            await db.execute('''
            CREATE TABLE pending_sync (
              client_run_id TEXT PRIMARY KEY,
              mode TEXT NOT NULL,
              score INTEGER NOT NULL,
              correct INTEGER NOT NULL,
              attempted INTEGER NOT NULL,
              best_combo INTEGER NOT NULL,
              rescue_used INTEGER NOT NULL,
              status TEXT NOT NULL,
              attempts INTEGER NOT NULL DEFAULT 0
            )
          ''');
          },
        ),
      );
      await v3.insert('game_results', {
        'id': 'legacy-run',
        'mode': 'survival',
        'score': 250,
        'correct': 2,
        'attempted': 2,
        'best_combo': 2,
        'ended_at': '2026-01-01T00:00:00.000Z',
        'rescue_used': 0,
      });
      await v3.insert('pending_sync', {
        'client_run_id': 'legacy-pending',
        'mode': 'survival',
        'score': 250,
        'correct': 2,
        'attempted': 2,
        'best_combo': 2,
        'rescue_used': 0,
        'status': 'pending',
        'attempts': 3,
      });
      await v3.close();

      final v4 = await openAppDatabase(path: path);
      addTearDown(v4.close);
      expect(await v4.getVersion(), 4);

      final results = await v4.query('game_results');
      expect(results, hasLength(1));
      expect(results.single['id'], 'legacy-run');
      expect(results.single['score'], 250);
      expect(results.single['owner_key'], 'guest');

      final pending = await v4.query('pending_sync');
      expect(pending, hasLength(1));
      expect(pending.single['client_run_id'], 'legacy-pending');
      expect(pending.single['attempts'], 3);
      expect(pending.single['status'], 'pending');
      expect(pending.single['owner_key'], 'guest');
    },
  );
}
