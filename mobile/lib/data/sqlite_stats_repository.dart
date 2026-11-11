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
  Future<void> deleteResults({required String ownerKey}) async {
    await _db.delete(
      'game_results',
      where: 'owner_key = ?',
      whereArgs: [ownerKey],
    );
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
      'owner_key': result.ownerKey,
    });
  }

  @override
  Future<int> bestScore({required String ownerKey}) async {
    final rows = await _db.rawQuery(
      'SELECT MAX(score) AS v FROM game_results WHERE owner_key = ?',
      [ownerKey],
    );
    return _asInt(rows.first['v']);
  }

  @override
  Future<int> gamesPlayed({required String ownerKey}) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) AS v FROM game_results WHERE owner_key = ?',
      [ownerKey],
    );
    return _asInt(rows.first['v']);
  }

  @override
  Future<int> bestCombo({required String ownerKey}) async {
    final rows = await _db.rawQuery(
      'SELECT MAX(best_combo) AS v FROM game_results WHERE owner_key = ?',
      [ownerKey],
    );
    return _asInt(rows.first['v']);
  }

  @override
  Future<List<GameResult>> allResults({required String ownerKey}) async {
    final rows = await _db.query(
      'game_results',
      where: 'owner_key = ?',
      whereArgs: [ownerKey],
      orderBy: 'ended_at ASC',
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<List<GameResult>> recentResults({
    required String ownerKey,
    int limit = 10,
  }) async {
    final rows = await _db.query(
      'game_results',
      where: 'owner_key = ?',
      whereArgs: [ownerKey],
      orderBy: 'ended_at DESC',
      limit: limit,
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<bool> hapticsEnabled() async => _boolPref('haptics_enabled', true);

  @override
  Future<void> setHapticsEnabled(bool value) =>
      _setPref('haptics_enabled', value ? '1' : '0');

  @override
  Future<bool> reduceMotion() async => _boolPref('reduce_motion', false);

  @override
  Future<void> setReduceMotion(bool value) =>
      _setPref('reduce_motion', value ? '1' : '0');

  @override
  Future<bool> musicEnabled() async => _boolPref('music_enabled', true);

  @override
  Future<void> setMusicEnabled(bool value) =>
      _setPref('music_enabled', value ? '1' : '0');

  @override
  Future<bool> sfxEnabled() async => _boolPref('sfx_enabled', true);

  @override
  Future<void> setSfxEnabled(bool value) =>
      _setPref('sfx_enabled', value ? '1' : '0');

  Future<bool> _boolPref(String key, bool fallback) async {
    final rows = await _db.query(
      'local_profile',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return fallback;
    }
    return rows.first['value'] == '1';
  }

  Future<void> _setPref(String key, String value) async {
    await _db.insert('local_profile', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  GameResult _fromRow(Map<String, Object?> row) {
    return GameResult(
      id: row['id'] as String,
      mode: modeFromColumn(row['mode'] as String? ?? 'practice'),
      score: _asInt(row['score']),
      correct: _asInt(row['correct']),
      attempted: _asInt(row['attempted']),
      bestCombo: _asInt(row['best_combo']),
      endedAt:
          DateTime.tryParse(row['ended_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      rescueUsed: _asInt(row['rescue_used']) == 1,
      ownerKey: row['owner_key'] as String? ?? 'guest',
    );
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
