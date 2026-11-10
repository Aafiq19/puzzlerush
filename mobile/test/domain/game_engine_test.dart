import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/game_engine.dart';
import 'package:puzzlerush/domain/game_event.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/math_puzzle.dart';
import 'package:puzzlerush/domain/rescue_outcome.dart';

MathPuzzle _puzzle([int answer = 8]) {
  return MathPuzzle(
    prompt: 'What is 4 + 4?',
    answer: answer,
    options: [6, 8, 10, 12],
  );
}

void main() {
  late GameEngine engine;

  setUp(() {
    engine = GameEngine();
  });

  test('five correct answers score 675; the sixth awards 150 to reach 825', () {
    engine.start(mode: GameModeConfig.practice, puzzle: _puzzle());
    for (var i = 0; i < 5; i++) {
      engine.answer(8);
      engine.continueNext(_puzzle());
    }
    expect(engine.state.score, 675);
    expect(engine.state.comboStreak, 5);

    final result = engine.answer(8);
    expect(result.event, isA<AnswerCorrect>());
    expect((result.event as AnswerCorrect).pointsAwarded, 150);
    expect(result.state.score, 825);
    expect(result.state.comboStreak, 6);
  });

  test(
    'wrong answer costs a life, resets combo, and leaves score unchanged',
    () {
      engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
      engine.answer(8);
      engine.continueNext(_puzzle());
      expect(engine.state.score, 100);
      final result = engine.answer(6);
      expect(result.event, isA<AnswerIncorrect>());
      expect(result.state.score, 100);
      expect(result.state.comboStreak, 0);
      expect(result.state.lives, 2);
    },
  );

  test('Puzzle Rush ends after 10 finished rounds', () {
    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    for (var round = 1; round <= 9; round++) {
      engine.answer(8);
      engine.continueNext(_puzzle());
    }
    engine.answer(8);
    final result = engine.continueNext(_puzzle());
    expect(result.event, isA<RoundsCompleted>());
    expect(result.state.phase, GamePhase.gameOver);
    expect(result.state.gameOverReason, GameOverReason.roundsCompleted);
    expect(result.state.round, 10);
  });

  test('Puzzle Rush ends when the 90-second total clock expires', () {
    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    EngineResult? last;
    for (var i = 0; i < 90; i++) {
      last = engine.tick();
    }
    expect(last!.event, isA<TimeExpired>());
    expect(last.state.phase, GamePhase.gameOver);
    expect(last.state.remainingSeconds, 0);
  });

  test('tick does not count down during feedback or pause', () {
    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    engine.answer(8);
    expect(engine.state.remainingSeconds, 90);
    engine.tick();
    expect(engine.state.remainingSeconds, 90);

    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    engine.pause();
    engine.tick();
    expect(engine.state.remainingSeconds, 90);
    expect(engine.state.phase, GamePhase.paused);
  });

  test('Survival timeout costs a life and resets combo', () {
    engine.start(mode: GameModeConfig.survival, puzzle: _puzzle());
    engine.answer(8);
    engine.continueNext(_puzzle());
    expect(engine.state.comboStreak, 1);
    expect(engine.state.remainingSeconds, 20);

    EngineResult? last;
    for (var i = 0; i < 20; i++) {
      last = engine.tick();
    }
    expect(last!.event, isA<PuzzleTimeout>());
    expect(last.state.lives, 2);
    expect(last.state.comboStreak, 0);
    expect(last.state.score, 100);
    expect(last.state.phase, GamePhase.showingFeedback);
  });

  test('zero lives after feedback ends the run', () {
    engine.start(mode: GameModeConfig.survival, puzzle: _puzzle());
    engine.answer(6);
    engine.continueNext(_puzzle());
    engine.answer(6);
    engine.continueNext(_puzzle());
    engine.answer(6);
    final result = engine.continueNext(_puzzle());
    expect(result.event, isA<LivesDepleted>());
    expect(result.state.phase, GamePhase.gameOver);
  });

  test('Practice has no lives or timer and does not end on a wrong answer', () {
    engine.start(mode: GameModeConfig.practice, puzzle: _puzzle());
    expect(engine.state.lives, isNull);
    expect(engine.state.remainingSeconds, isNull);
    engine.answer(6);
    final result = engine.continueNext(_puzzle());
    expect(result.state.phase, GamePhase.awaitingAnswer);
    expect(result.state.lives, isNull);
    engine.tick();
    expect(engine.state.phase, GamePhase.awaitingAnswer);
  });

  test(
    'last-life miss can offer rescue once; Practice and time expiry never do',
    () {
      engine.start(mode: GameModeConfig.survival, puzzle: _puzzle());
      engine.answer(6);
      engine.continueNext(_puzzle());
      engine.answer(6);
      engine.continueNext(_puzzle());
      engine.answer(6);
      expect(engine.canOfferRescue, isTrue);
      expect(engine.offerRescue().event, isA<RescueOffered>());
      expect(engine.state.phase, GamePhase.offeringRescue);
      expect(engine.state.remainingSeconds, 20);
      engine.tick();
      expect(engine.state.remainingSeconds, 20);

      engine.resolveRescue(RescueOutcome.succeeded);
      expect(engine.state.lives, 1);
      expect(engine.state.rescueUsed, isTrue);
      final continued = engine.continueNext(_puzzle());
      expect(continued.state.phase, GamePhase.awaitingAnswer);
      expect(continued.state.lives, 1);

      engine.answer(6);
      expect(engine.canOfferRescue, isFalse);
      final ended = engine.continueNext(_puzzle());
      expect(ended.event, isA<LivesDepleted>());

      engine.start(mode: GameModeConfig.practice, puzzle: _puzzle());
      engine.answer(6);
      expect(engine.canOfferRescue, isFalse);

      engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
      for (var i = 0; i < 90; i++) {
        engine.tick();
      }
      expect(engine.state.phase, GamePhase.gameOver);
      expect(engine.canOfferRescue, isFalse);
    },
  );

  test('declining rescue ends the run', () {
    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    engine.answer(6);
    engine.continueNext(_puzzle());
    engine.answer(6);
    engine.continueNext(_puzzle());
    engine.answer(6);
    engine.offerRescue();
    final result = engine.resolveRescue(RescueOutcome.declined);
    expect(result.state.phase, GamePhase.gameOver);
    expect(result.state.gameOverReason, GameOverReason.livesDepleted);
  });

  test('pause then resume returns to awaiting an answer', () {
    engine.start(mode: GameModeConfig.puzzleRush, puzzle: _puzzle());
    engine.pause();
    expect(engine.state.phase, GamePhase.paused);
    engine.resume();
    expect(engine.state.phase, GamePhase.awaitingAnswer);
  });
}
