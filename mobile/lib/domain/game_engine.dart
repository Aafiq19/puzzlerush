import 'game_event.dart';
import 'game_mode.dart';
import 'game_state.dart';
import 'math_puzzle.dart';
import 'rescue_outcome.dart';
import 'scoring.dart';

class EngineResult {
  const EngineResult({required this.state, this.event});

  final GameState state;
  final GameEvent? event;
}

/// Pure rules engine. No Flutter, I/O, or timers — the caller invokes [tick].
class GameEngine {
  GameState _state = GameState(
    mode: GameModeConfig.practice,
    phase: GamePhase.idle,
    round: 0,
    score: 0,
    comboStreak: 0,
    bestCombo: 0,
    correctCount: 0,
    attemptedCount: 0,
  );

  GameState get state => _state;

  EngineResult start({
    required GameModeConfig mode,
    required MathPuzzle puzzle,
    int level = 1,
  }) {
    _state = GameState(
      mode: mode,
      phase: GamePhase.awaitingAnswer,
      round: 1,
      score: 0,
      comboStreak: 0,
      bestCombo: 0,
      correctCount: 0,
      attemptedCount: 0,
      lives: mode.startingLives,
      remainingSeconds: mode.timeLimitSeconds,
      puzzle: puzzle,
      level: level < 1 ? 1 : level,
    );
    return EngineResult(state: _state);
  }

  EngineResult answer(int selected) {
    _assertPhase(GamePhase.awaitingAnswer);
    final puzzle = _state.puzzle;
    if (puzzle == null) {
      throw StateError('No puzzle is presented');
    }

    final correct = puzzle.isCorrect(selected);
    if (correct) {
      return _applyCorrect(selected);
    }
    return _applyIncorrect(selected, timeout: false);
  }

  EngineResult tick() {
    if (_state.phase != GamePhase.awaitingAnswer) {
      return EngineResult(state: _state);
    }
    final remaining = _state.remainingSeconds;
    if (remaining == null) {
      return EngineResult(state: _state);
    }
    if (remaining <= 1) {
      if (_state.mode.timeIsPerPuzzle) {
        return _applyIncorrect(_state.puzzle?.answer ?? 0, timeout: true);
      }
      _state = _state.copyWith(
        phase: GamePhase.gameOver,
        remainingSeconds: 0,
        gameOverReason: GameOverReason.timeExpired,
      );
      return EngineResult(state: _state, event: const TimeExpired());
    }
    _state = _state.copyWith(remainingSeconds: remaining - 1);
    return EngineResult(state: _state);
  }

  bool get canOfferRescue {
    if (_state.rescueUsed) {
      return false;
    }
    if (_state.mode.startingLives == null) {
      return false;
    }
    if (_state.phase != GamePhase.showingFeedback) {
      return false;
    }
    final lives = _state.lives;
    return lives != null && lives <= 0;
  }

  EngineResult offerRescue() {
    if (!canOfferRescue) {
      return EngineResult(state: _state);
    }
    _state = _state.copyWith(phase: GamePhase.offeringRescue);
    return EngineResult(state: _state, event: const RescueOffered());
  }

  EngineResult resolveRescue(RescueOutcome outcome) {
    _assertPhase(GamePhase.offeringRescue);
    if (outcome == RescueOutcome.succeeded) {
      _state = _state.copyWith(
        phase: GamePhase.showingFeedback,
        lives: 1,
        rescueUsed: true,
      );
      return EngineResult(state: _state);
    }
    _state = _state.copyWith(
      phase: GamePhase.gameOver,
      rescueUsed: true,
      gameOverReason: GameOverReason.livesDepleted,
    );
    return EngineResult(state: _state, event: const LivesDepleted());
  }

  EngineResult pause() {
    if (_state.phase == GamePhase.paused ||
        _state.phase == GamePhase.gameOver ||
        _state.phase == GamePhase.idle ||
        _state.phase == GamePhase.offeringRescue) {
      return EngineResult(state: _state);
    }
    _state = _state.copyWith(
      phase: GamePhase.paused,
      phaseBeforePause: _state.phase,
    );
    return EngineResult(state: _state, event: const GamePaused());
  }

  EngineResult resume() {
    if (_state.phase != GamePhase.paused) {
      return EngineResult(state: _state);
    }
    _state = _state.copyWith(
      phase: _state.phaseBeforePause ?? GamePhase.awaitingAnswer,
      clearPhaseBeforePause: true,
    );
    return EngineResult(state: _state, event: const GameResumed());
  }

  EngineResult continueNext(MathPuzzle nextPuzzle) {
    _assertPhase(GamePhase.showingFeedback);
    final ending = _endAfterFeedback();
    if (ending != null) {
      return ending;
    }
    final nextRound = _state.round + 1;
    _state = _state.copyWith(
      phase: GamePhase.awaitingAnswer,
      round: nextRound,
      puzzle: nextPuzzle,
      remainingSeconds: _state.mode.timeIsPerPuzzle
          ? _state.mode.timeLimitSeconds
          : _state.remainingSeconds,
      clearLastSelected: true,
      clearLastAnswerCorrect: true,
      clearLastPointsAwarded: true,
    );
    return EngineResult(state: _state);
  }

  EngineResult _applyCorrect(int selected) {
    final streak = _state.comboStreak + 1;
    final points = Scoring.pointsForCorrect(streak);
    final best = streak > _state.bestCombo ? streak : _state.bestCombo;
    _state = _state.copyWith(
      phase: GamePhase.showingFeedback,
      score: _state.score + points,
      comboStreak: streak,
      bestCombo: best,
      correctCount: _state.correctCount + 1,
      attemptedCount: _state.attemptedCount + 1,
      lastSelected: selected,
      lastAnswerCorrect: true,
      lastPointsAwarded: points,
    );
    return EngineResult(
      state: _state,
      event: AnswerCorrect(pointsAwarded: points, comboStreak: streak),
    );
  }

  EngineResult _applyIncorrect(int selected, {required bool timeout}) {
    final lives = _state.lives;
    final nextLives = lives == null ? null : lives - 1;
    _state = _state.copyWith(
      phase: GamePhase.showingFeedback,
      comboStreak: 0,
      attemptedCount: _state.attemptedCount + 1,
      lives: nextLives,
      lastSelected: timeout ? null : selected,
      lastAnswerCorrect: false,
      lastPointsAwarded: 0,
    );
    final GameEvent event = timeout
        ? PuzzleTimeout(livesRemaining: nextLives)
        : AnswerIncorrect(livesRemaining: nextLives);
    return EngineResult(state: _state, event: event);
  }

  EngineResult? _endAfterFeedback() {
    final lives = _state.lives;
    if (lives != null && lives <= 0) {
      _state = _state.copyWith(
        phase: GamePhase.gameOver,
        gameOverReason: GameOverReason.livesDepleted,
      );
      return EngineResult(state: _state, event: const LivesDepleted());
    }
    final limit = _state.mode.roundLimit;
    if (limit != null && _state.round >= limit) {
      _state = _state.copyWith(
        phase: GamePhase.gameOver,
        gameOverReason: GameOverReason.roundsCompleted,
      );
      return EngineResult(state: _state, event: const RoundsCompleted());
    }
    return null;
  }

  void _assertPhase(GamePhase expected) {
    if (_state.phase != expected) {
      throw StateError('Expected $expected but was ${_state.phase}');
    }
  }
}
