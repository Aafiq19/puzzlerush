import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/domain/rescue_outcome.dart';
import 'package:puzzlerush/state/game_controller.dart';

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

Timer unusedTicker(Duration period, void Function() onTick) => _IdleTimer();

void main() {
  late GameController controller;

  setUp(() {
    controller = GameController(
      generator: MathPuzzleGenerator(random: Random(1)),
      tickerFactory: unusedTicker,
    );
  });

  tearDown(() {
    controller.dispose();
  });

  test('start presents a puzzle without revealing the answer in the prompt as the only option', () {
    controller.start(GameModeConfig.practice);
    expect(controller.state.phase, GamePhase.awaitingAnswer);
    expect(controller.state.puzzle, isNotNull);
    expect(controller.state.puzzle!.options, hasLength(4));
  });

  test('selectAnswer then continue loads the next round', () {
    controller.start(GameModeConfig.practice);
    final first = controller.state.puzzle!.prompt;
    final answer = controller.state.puzzle!.answer;
    controller.selectAnswer(answer);
    expect(controller.state.phase, GamePhase.showingFeedback);
    expect(controller.state.lastAnswerCorrect, isTrue);
    controller.continueAfterFeedback();
    expect(controller.state.phase, GamePhase.awaitingAnswer);
    expect(controller.state.round, 2);
    expect(controller.state.puzzle!.prompt, isNot(first));
  });

  test('three Survival misses offer rescue; decline ends the run', () {
    controller.start(GameModeConfig.survival);
    for (var i = 0; i < 3; i++) {
      final wrong = controller.state.puzzle!.options
          .firstWhere((n) => n != controller.state.puzzle!.answer);
      controller.selectAnswer(wrong);
      controller.continueAfterFeedback();
    }
    expect(controller.state.phase, GamePhase.offeringRescue);
    controller.resolveRescue(RescueOutcome.declined);
    expect(controller.state.phase, GamePhase.gameOver);
    expect(controller.state.gameOverReason, GameOverReason.livesDepleted);
  });

  test('a successful rescue restores one life and continues the run', () {
    controller.start(GameModeConfig.survival);
    for (var i = 0; i < 3; i++) {
      final wrong = controller.state.puzzle!.options
          .firstWhere((n) => n != controller.state.puzzle!.answer);
      controller.selectAnswer(wrong);
      controller.continueAfterFeedback();
    }
    controller.resolveRescue(RescueOutcome.succeeded);
    expect(controller.state.phase, GamePhase.awaitingAnswer);
    expect(controller.state.lives, 1);
    expect(controller.state.rescueUsed, isTrue);
    expect(controller.state.round, 4);
  });

  test('handleTick reduces Puzzle Rush time', () {
    controller.start(GameModeConfig.puzzleRush);
    expect(controller.state.remainingSeconds, 90);
    controller.handleTick();
    expect(controller.state.remainingSeconds, 89);
  });

  test('pause holds the clock', () {
    controller.start(GameModeConfig.puzzleRush);
    controller.pause();
    controller.handleTick();
    expect(controller.state.remainingSeconds, 90);
    expect(controller.state.phase, GamePhase.paused);
    controller.resume();
    expect(controller.state.phase, GamePhase.awaitingAnswer);
  });
}
