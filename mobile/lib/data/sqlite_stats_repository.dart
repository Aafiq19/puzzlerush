import 'package:sqflite/sqflite.dart';

import '../domain/game_result.dart';
import 'stats_repository.dart';

class SqliteStatsRepository implements StatsRepository {
  SqliteStatsRepository(this._db);

  final Database _db;

  @override
  Future<String> displayName() async {
    final rows = await _db.query(
      'local_profile',
      where: 'key = ?',
      whereArgs: ['display_name'],
      limit: 1,
    );
    if (rows.isEmpty) {
      return 'Guest';
    }
    return rows.first['value'] as String? ?? 'Guest';
  }

  @override
  Future<void> setDisplayName(String name) async {
    final trimmed = name.trim();
    final value = trimmed.isEmpty ? 'Guest' : trimmed;
    await _db.insert('local_profile', {
      'key': 'display_name',
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> insertResult(GameResult result) async {
    await _db.insert('game_results', {
      'id': result.id,
      'mode': modeToColumn(result.mode),
      'score': result.score,
      'correct': result.correct,
      'attempted': result.attempted,
      'best_combo': result.bestCombo,
      'ended_at': result.endedAt.toIso8601String(),
      'rescue_used': result.rescueUsed ? 1 : 0,
    });
  }

  @override
  Future<int> bestScore() async {
    final rows = await _db.rawQuery(
      'SELECT MAX(score) AS v FROM game_results',
    );
    return _asInt(rows.first['v']);
  }

  @override
  Future<int> gamesPlayed() async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS v FROM game_results',
    );
    return _asInt(rows.first['v']);
  }

  @override
  Future<int> bestCombo() async {
    final rows = await _db.rawQuery(
      'SELECT MAX(best_combo) AS v FROM game_results',
    );
    return _asInt(rows.first['v']);
  }
}

int _asInt(Object? value) {
  if (value == null) {
    return 0;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse('$value') ?? 0;
}
