sealed class GameEvent {
  const GameEvent();
}

final class AnswerCorrect extends GameEvent {
  const AnswerCorrect({required this.pointsAwarded, required this.comboStreak});

  final int pointsAwarded;
  final int comboStreak;
}

final class AnswerIncorrect extends GameEvent {
  const AnswerIncorrect({required this.livesRemaining});

  /// `null` in Practice (no lives).
  final int? livesRemaining;
}

final class PuzzleTimeout extends GameEvent {
  const PuzzleTimeout({required this.livesRemaining});

  final int? livesRemaining;
}

final class TimeExpired extends GameEvent {
  const TimeExpired();
}

final class LivesDepleted extends GameEvent {
  const LivesDepleted();
}

final class RoundsCompleted extends GameEvent {
  const RoundsCompleted();
}

final class GamePaused extends GameEvent {
  const GamePaused();
}

final class GameResumed extends GameEvent {
  const GameResumed();
}

final class RescueOffered extends GameEvent {
  const RescueOffered();
}
