import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/domain/owner_keys.dart';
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

  test('start captures level and restart keeps it', () {
    controller.start(GameModeConfig.survival, level: 4);
    expect(controller.level, 4);
    expect(controller.state.level, 4);
    controller.restart();
    expect(controller.level, 4);
    expect(controller.state.level, 4);
    expect(controller.state.round, 1);
  });

  test('start captures ownerKey and restart keeps it', () {
    controller.start(
      GameModeConfig.practice,
      ownerKey: OwnerKeys.account('alice'),
    );
    expect(controller.ownerKey, OwnerKeys.account('alice'));
    controller.restart();
    expect(controller.ownerKey, OwnerKeys.account('alice'));
  });

  test(
    'start presents a puzzle without revealing the answer in the prompt as the only option',
    () {
      controller.start(GameModeConfig.practice);
      expect(controller.state.phase, GamePhase.awaitingAnswer);
      expect(controller.state.puzzle, isNotNull);
      expect(controller.state.puzzle!.options, hasLength(4));
    },
  );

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
      final wrong = controller.state.puzzle!.options.firstWhere(
        (n) => n != controller.state.puzzle!.answer,
      );
      controller.selectAnswer(wrong);
      controller.continueAfterFeedback();
    }
    expect(controller.state.phase, GamePhase.offeringRescue);
    expect(controller.tickerIsActive, isFalse);
    controller.resolveRescue(RescueOutcome.declined);
    expect(controller.state.phase, GamePhase.gameOver);
    expect(controller.state.gameOverReason, GameOverReason.livesDepleted);
  });

  test('a successful rescue restores one life and continues the run', () {
    controller.start(GameModeConfig.survival);
    for (var i = 0; i < 3; i++) {
      final wrong = controller.state.puzzle!.options.firstWhere(
        (n) => n != controller.state.puzzle!.answer,
      );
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

  test('ticker runs only while awaiting a timed answer', () {
    var started = 0;
    var cancelled = 0;
    late GameController timed;
    timed = GameController(
      generator: MathPuzzleGenerator(random: Random(1)),
      tickerFactory: (period, onTick) {
        started += 1;
        return _RecordingTimer(() => cancelled += 1);
      },
    );
    addTearDown(timed.dispose);

    timed.start(GameModeConfig.practice);
    expect(timed.tickerIsActive, isFalse);
    expect(started, 0);

    timed.start(GameModeConfig.puzzleRush);
    expect(timed.tickerIsActive, isTrue);
    expect(started, 1);

    timed.selectAnswer(timed.state.puzzle!.answer);
    expect(timed.state.phase, GamePhase.showingFeedback);
    expect(timed.tickerIsActive, isFalse);
    expect(cancelled, 1);

    timed.continueAfterFeedback();
    expect(timed.state.phase, GamePhase.awaitingAnswer);
    expect(timed.tickerIsActive, isTrue);
    expect(started, 2);

    timed.pause();
    expect(timed.tickerIsActive, isFalse);
    timed.resume();
    expect(timed.tickerIsActive, isTrue);
    expect(started, 3);
  });
}

class _RecordingTimer implements Timer {
  _RecordingTimer(this._onCancel);

  final void Function() _onCancel;
  var _active = true;

  @override
  void cancel() {
    if (!_active) {
      return;
    }
    _active = false;
    _onCancel();
  }

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}
