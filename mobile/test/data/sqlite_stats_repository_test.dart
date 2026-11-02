import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/data/db.dart';
import 'package:puzzlerush/data/sqlite_stats_repository.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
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

    expect(await repo.displayName(), 'Guest');
    expect(await repo.bestScore(), 0);
    expect(await repo.gamesPlayed(), 0);

    await repo.setDisplayName('Aafiq');
    expect(await repo.displayName(), 'Aafiq');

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

    expect(await repo.bestScore(), 400);
    expect(await repo.gamesPlayed(), 2);
    expect(await repo.bestCombo(), 3);
  });
}
