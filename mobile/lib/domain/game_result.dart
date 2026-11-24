import 'client_run_id.dart';
import 'game_mode.dart';
import 'game_state.dart';
import 'owner_keys.dart';

class GameResult {
  const GameResult({
    required this.id,
    required this.mode,
    required this.score,
    required this.correct,
    required this.attempted,
    required this.bestCombo,
    required this.endedAt,
    this.rescueUsed = false,
    this.ownerKey = OwnerKeys.guest,
    this.level = 1,
  });

  final String id;
  final GameModeId mode;
  final int score;
  final int correct;
  final int attempted;
  final int bestCombo;
  final DateTime endedAt;
  final bool rescueUsed;
  final String ownerKey;
  final int level;

  factory GameResult.fromState(
    GameState state, {
    String? id,
    DateTime? endedAt,
    String ownerKey = OwnerKeys.guest,
  }) {
    return GameResult(
      id: id ?? newClientRunId(),
      mode: state.mode.id,
      score: state.score,
      correct: state.correctCount,
      attempted: state.attemptedCount,
      bestCombo: state.bestCombo,
      endedAt: endedAt ?? DateTime.now().toUtc(),
      rescueUsed: state.rescueUsed,
      ownerKey: ownerKey,
      level: state.level < 1 ? 1 : state.level,
    );
  }
}

class LocalStats {
  const LocalStats({
    this.displayName = 'Guest',
    this.bestScore = 0,
    this.gamesPlayed = 0,
    this.bestCombo = 0,
    this.hapticsEnabled = true,
    this.reduceMotion = false,
    this.musicEnabled = true,
    this.sfxEnabled = true,
  });

  final String displayName;
  final int bestScore;
  final int gamesPlayed;
  final int bestCombo;
  final bool hapticsEnabled;
  final bool reduceMotion;
  final bool musicEnabled;
  final bool sfxEnabled;
}
