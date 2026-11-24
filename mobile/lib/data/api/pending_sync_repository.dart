import 'package:sqflite/sqflite.dart';

import '../../domain/game_result.dart';
import '../stats_repository.dart';

const pendingStatus = 'pending';
const rejectedStatus = 'rejected';

class PendingSyncRepository {
  PendingSyncRepository(this._db);

  final Database _db;

  Future<void> enqueue(GameResult result) async {
    await _db.insert('pending_sync', {
      'client_run_id': result.id,
      'mode': modeToColumn(result.mode),
      'score': result.score,
      'correct': result.correct,
      'attempted': result.attempted,
      'best_combo': result.bestCombo,
      'rescue_used': result.rescueUsed ? 1 : 0,
      'status': pendingStatus,
      'attempts': 0,
      'owner_key': result.ownerKey,
      'level': result.level < 1 ? 1 : result.level,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<List<GameResult>> pending({String? ownerKey}) async {
    final rows = await _db.query(
      'pending_sync',
      where: ownerKey == null ? 'status = ?' : 'status = ? AND owner_key = ?',
      whereArgs: ownerKey == null ? [pendingStatus] : [pendingStatus, ownerKey],
      orderBy: 'attempts ASC',
    );
    return rows.map(_fromRow).toList();
  }

  Future<void> deleteForOwner(String ownerKey) async {
    await _db.delete(
      'pending_sync',
      where: 'owner_key = ?',
      whereArgs: [ownerKey],
    );
  }

  Future<void> markSynced(String clientRunId) async {
    await _db.delete(
      'pending_sync',
      where: 'client_run_id = ?',
      whereArgs: [clientRunId],
    );
  }

  Future<void> markRejected(String clientRunId) async {
    await _db.update(
      'pending_sync',
      {'status': rejectedStatus},
      where: 'client_run_id = ?',
      whereArgs: [clientRunId],
    );
  }

  Future<void> bumpAttempts(String clientRunId) async {
    await _db.rawUpdate(
      'UPDATE pending_sync SET attempts = attempts + 1 WHERE client_run_id = ?',
      [clientRunId],
    );
  }

  GameResult _fromRow(Map<String, Object?> row) {
    return GameResult(
      id: row['client_run_id'] as String,
      mode: modeFromColumn(row['mode'] as String),
      score: row['score'] as int,
      correct: row['correct'] as int,
      attempted: row['attempted'] as int,
      bestCombo: row['best_combo'] as int,
      endedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      rescueUsed: (row['rescue_used'] as int) == 1,
      ownerKey: row['owner_key'] as String? ?? 'guest',
      level: row['level'] is int ? row['level'] as int : 1,
    );
  }
}
