import 'game_mode.dart';
import 'math_puzzle.dart';

enum GamePhase {
  idle,
  awaitingAnswer,
  showingFeedback,
  offeringRescue,
  paused,
  gameOver,
}

enum GameOverReason { livesDepleted, roundsCompleted, timeExpired }

class GameState {
  const GameState({
    required this.mode,
    required this.phase,
    required this.round,
    required this.score,
    required this.comboStreak,
    required this.bestCombo,
    required this.correctCount,
    required this.attemptedCount,
    this.lives,
    this.remainingSeconds,
    this.puzzle,
    this.lastSelected,
    this.lastAnswerCorrect,
    this.lastPointsAwarded,
    this.gameOverReason,
    this.phaseBeforePause,
    this.rescueUsed = false,
    this.level = 1,
  });

  final GameModeConfig mode;
  final GamePhase phase;
  final int round;
  final int score;
  final int comboStreak;
  final int bestCombo;
  final int correctCount;
  final int attemptedCount;
  final int? lives;
  final int? remainingSeconds;
  final MathPuzzle? puzzle;
  final int? lastSelected;
  final bool? lastAnswerCorrect;
  final int? lastPointsAwarded;
  final GameOverReason? gameOverReason;
  final GamePhase? phaseBeforePause;
  final bool rescueUsed;
  final int level;

  bool get hasLives => lives != null;

  GameState copyWith({
    GameModeConfig? mode,
    GamePhase? phase,
    int? round,
    int? score,
    int? comboStreak,
    int? bestCombo,
    int? correctCount,
    int? attemptedCount,
    int? lives,
    bool clearLives = false,
    int? remainingSeconds,
    bool clearRemainingSeconds = false,
    MathPuzzle? puzzle,
    bool clearPuzzle = false,
    int? lastSelected,
    bool clearLastSelected = false,
    bool? lastAnswerCorrect,
    bool clearLastAnswerCorrect = false,
    int? lastPointsAwarded,
    bool clearLastPointsAwarded = false,
    GameOverReason? gameOverReason,
    bool clearGameOverReason = false,
    GamePhase? phaseBeforePause,
    bool clearPhaseBeforePause = false,
    bool? rescueUsed,
    int? level,
  }) {
    return GameState(
      mode: mode ?? this.mode,
      phase: phase ?? this.phase,
      round: round ?? this.round,
      score: score ?? this.score,
      comboStreak: comboStreak ?? this.comboStreak,
      bestCombo: bestCombo ?? this.bestCombo,
      correctCount: correctCount ?? this.correctCount,
      attemptedCount: attemptedCount ?? this.attemptedCount,
      lives: clearLives ? null : (lives ?? this.lives),
      remainingSeconds: clearRemainingSeconds
          ? null
          : (remainingSeconds ?? this.remainingSeconds),
      puzzle: clearPuzzle ? null : (puzzle ?? this.puzzle),
      lastSelected: clearLastSelected
          ? null
          : (lastSelected ?? this.lastSelected),
      lastAnswerCorrect: clearLastAnswerCorrect
          ? null
          : (lastAnswerCorrect ?? this.lastAnswerCorrect),
      lastPointsAwarded: clearLastPointsAwarded
          ? null
          : (lastPointsAwarded ?? this.lastPointsAwarded),
      gameOverReason: clearGameOverReason
          ? null
          : (gameOverReason ?? this.gameOverReason),
      phaseBeforePause: clearPhaseBeforePause
          ? null
          : (phaseBeforePause ?? this.phaseBeforePause),
      rescueUsed: rescueUsed ?? this.rescueUsed,
      level: level ?? this.level,
    );
  }
}
