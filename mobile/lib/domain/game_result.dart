import 'client_run_id.dart';
import 'game_mode.dart';
import 'game_state.dart';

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
  });

  final String id;
  final GameModeId mode;
  final int score;
  final int correct;
  final int attempted;
  final int bestCombo;
  final DateTime endedAt;
  final bool rescueUsed;

  factory GameResult.fromState(GameState state, {String? id, DateTime? endedAt}) {
    return GameResult(
      id: id ?? newClientRunId(),
      mode: state.mode.id,
      score: state.score,
      correct: state.correctCount,
      attempted: state.attemptedCount,
      bestCombo: state.bestCombo,
      endedAt: endedAt ?? DateTime.now().toUtc(),
      rescueUsed: state.rescueUsed,
    );
  }
}

class LocalStats {
  const LocalStats({
    this.displayName = 'Guest',
    this.bestScore = 0,
    this.gamesPlayed = 0,
    this.bestCombo = 0,
  });

  final String displayName;
  final int bestScore;
  final int gamesPlayed;
  final int bestCombo;
}
