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

  test('fresh database creates v6 tables with owner_key and level', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);

    expect(await db.getVersion(), 6);
    final resultInfo = await db.rawQuery('PRAGMA table_info(game_results)');
    final pendingInfo = await db.rawQuery('PRAGMA table_info(pending_sync)');
    final progressInfo = await db.rawQuery('PRAGMA table_info(level_progress)');
    expect(resultInfo.any((row) => row['name'] == 'owner_key'), isTrue);
    expect(resultInfo.any((row) => row['name'] == 'level'), isTrue);
    expect(pendingInfo.any((row) => row['name'] == 'owner_key'), isTrue);
    expect(pendingInfo.any((row) => row['name'] == 'level'), isTrue);
    expect(progressInfo.any((row) => row['name'] == 'completed'), isTrue);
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
      expect(await v4.getVersion(), 6);

      final results = await v4.query('game_results');
      expect(results, hasLength(1));
      expect(results.single['id'], 'legacy-run');
      expect(results.single['score'], 250);
      expect(results.single['owner_key'], 'guest');
      expect(results.single['level'], 1);

      final pending = await v4.query('pending_sync');
      expect(pending, hasLength(1));
      expect(pending.single['client_run_id'], 'legacy-pending');
      expect(pending.single['attempts'], 3);
      expect(pending.single['status'], 'pending');
      expect(pending.single['owner_key'], 'guest');
      expect(pending.single['level'], 1);
    },
  );

  test('v4 databases keep existing rows and default them to level 1', () async {
    final path = p.join(
      Directory.systemTemp.path,
      'puzzlerush_v4_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    addTearDown(() async {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    });

    final v4 = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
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
              rescue_used INTEGER NOT NULL DEFAULT 0,
              owner_key TEXT NOT NULL DEFAULT 'guest'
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
              attempts INTEGER NOT NULL DEFAULT 0,
              owner_key TEXT NOT NULL DEFAULT 'guest'
            )
          ''');
          await db.execute('''
            CREATE TABLE rescue_cache (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              image BLOB NOT NULL,
              fish INTEGER NOT NULL,
              chest INTEGER NOT NULL,
              image_hash TEXT NOT NULL UNIQUE,
              fetched_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await v4.insert('game_results', {
      'id': 'kept-run',
      'mode': 'puzzleRush',
      'score': 100,
      'correct': 1,
      'attempted': 1,
      'best_combo': 1,
      'ended_at': '2026-01-01T00:00:00.000Z',
      'rescue_used': 0,
      'owner_key': 'user:alice',
    });
    await v4.close();

    final v5 = await openAppDatabase(path: path);
    addTearDown(v5.close);
    expect(await v5.getVersion(), 6);
    final results = await v5.query('game_results');
    expect(results.single['id'], 'kept-run');
    expect(results.single['owner_key'], 'user:alice');
    expect(results.single['level'], 1);
    final progress = await v5.query('level_progress');
    expect(progress, isEmpty);
  });

  test('v5 databases copy the shared nickname onto the guest only', () async {
    final path = p.join(
      Directory.systemTemp.path,
      'puzzlerush_v5_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    addTearDown(() async {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    });

    final v5 = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: (db, version) async {
          await createAppSchema(db, version);
          await db.delete(
            'local_profile',
            where: 'key = ?',
            whereArgs: ['display_name:guest'],
          );
          await db.insert('local_profile', {
            'key': 'display_name',
            'value': 'Aafiq',
          });
        },
      ),
    );
    await v5.close();

    final v6 = await openAppDatabase(path: path);
    addTearDown(v6.close);
    expect(await v6.getVersion(), 6);
    final names = await v6.query(
      'local_profile',
      where: 'key = ?',
      whereArgs: ['display_name:guest'],
    );
    expect(names.single['value'], 'Aafiq');
    final accounts = await v6.query(
      'local_profile',
      where: 'key = ?',
      whereArgs: ['display_name:user:alice'],
    );
    expect(accounts, isEmpty);
  });
}
