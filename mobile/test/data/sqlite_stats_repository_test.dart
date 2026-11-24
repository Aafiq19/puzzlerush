import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/db.dart';
import 'package:puzzlerush/data/sqlite_stats_repository.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('persists results and profile name in SQLite', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = SqliteStatsRepository(db);

    expect(await repo.displayName(ownerKey: OwnerKeys.guest), 'Guest');
    expect(
      await repo.displayName(ownerKey: OwnerKeys.account('alice')),
      'alice',
    );
    expect(await repo.bestScore(ownerKey: OwnerKeys.guest), 0);
    expect(await repo.gamesPlayed(ownerKey: OwnerKeys.guest), 0);

    await repo.setDisplayName('Aafiq', ownerKey: OwnerKeys.guest);
    await repo.setDisplayName('Nova', ownerKey: OwnerKeys.account('alice'));
    expect(await repo.displayName(ownerKey: OwnerKeys.guest), 'Aafiq');
    expect(await repo.displayName(ownerKey: OwnerKeys.account('alice')), 'Nova');

    await repo.insertResult(
      GameResult(
        id: '1',
        mode: GameModeId.practice,
        score: 100,
        correct: 1,
        attempted: 1,
        bestCombo: 1,
        endedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await repo.insertResult(
      GameResult(
        id: '2',
        mode: GameModeId.survival,
        score: 400,
        correct: 3,
        attempted: 4,
        bestCombo: 3,
        endedAt: DateTime.utc(2026, 1, 2),
      ),
    );

    expect(await repo.bestScore(ownerKey: OwnerKeys.guest), 400);
    expect(await repo.gamesPlayed(ownerKey: OwnerKeys.guest), 2);
    expect(await repo.bestCombo(ownerKey: OwnerKeys.guest), 3);
    expect(await repo.gamesPlayed(ownerKey: OwnerKeys.account('alice')), 0);

    expect(await repo.hapticsEnabled(), isTrue);
    await repo.setHapticsEnabled(false);
    expect(await repo.hapticsEnabled(), isFalse);
    expect(await repo.reduceMotion(), isFalse);
    await repo.setReduceMotion(true);
    expect(await repo.reduceMotion(), isTrue);
    expect(await repo.musicEnabled(), isTrue);
    expect(await repo.sfxEnabled(), isTrue);
    await repo.setMusicEnabled(false);
    await repo.setSfxEnabled(false);
    expect(await repo.musicEnabled(), isFalse);
    expect(await repo.sfxEnabled(), isFalse);
  });

  test('aggregates are isolated by owner_key', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = SqliteStatsRepository(db);
    await repo.insertResult(
      GameResult(
        id: 'guest',
        mode: GameModeId.practice,
        score: 50,
        correct: 1,
        attempted: 1,
        bestCombo: 1,
        endedAt: DateTime.utc(2026, 1, 1),
      ),
    );
    await repo.insertResult(
      GameResult(
        id: 'alice',
        mode: GameModeId.survival,
        score: 400,
        correct: 3,
        attempted: 3,
        bestCombo: 3,
        endedAt: DateTime.utc(2026, 1, 2),
        ownerKey: OwnerKeys.account('alice'),
      ),
    );

    expect(await repo.bestScore(ownerKey: OwnerKeys.guest), 50);
    expect(await repo.bestScore(ownerKey: OwnerKeys.account('alice')), 400);
    expect(await repo.bestScore(ownerKey: OwnerKeys.account('bob')), 0);
    expect(
      (await repo.allResults(ownerKey: OwnerKeys.account('alice'))).single.id,
      'alice',
    );
  });

  test('stores the run level and keeps level progress per owner', () async {
    final db = await openAppDatabase(path: inMemoryDatabasePath);
    addTearDown(db.close);
    final repo = SqliteStatsRepository(db);
    await repo.insertResult(
      GameResult(
        id: 'lvl',
        mode: GameModeId.survival,
        score: 300,
        correct: 2,
        attempted: 3,
        bestCombo: 2,
        endedAt: DateTime.utc(2026, 2, 1),
        ownerKey: OwnerKeys.account('alice'),
        level: 2,
      ),
    );
    expect(
      (await repo.allResults(ownerKey: OwnerKeys.account('alice'))).single.level,
      2,
    );

    await repo.recordLevelAttempt(
      ownerKey: OwnerKeys.guest,
      level: 1,
      score: 1000,
      completed: false,
    );
    await repo.recordLevelAttempt(
      ownerKey: OwnerKeys.account('alice'),
      level: 1,
      score: 300,
      completed: true,
    );
    await repo.recordLevelAttempt(
      ownerKey: OwnerKeys.account('alice'),
      level: 1,
      score: 100,
      completed: false,
    );

    final guest = await repo.levelProgress(ownerKey: OwnerKeys.guest);
    expect(guest.single.completed, isFalse);
    expect(guest.single.bestScore, 1000);

    final alice = await repo.levelProgress(
      ownerKey: OwnerKeys.account('alice'),
    );
    expect(alice.single.completed, isTrue);
    expect(alice.single.bestScore, 300);

    await repo.deleteResults(ownerKey: OwnerKeys.account('alice'));
    expect(
      await repo.levelProgress(ownerKey: OwnerKeys.account('alice')),
      isEmpty,
    );
    expect(await repo.levelProgress(ownerKey: OwnerKeys.guest), hasLength(1));
  });
}
