import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/state/game_controller.dart';
import 'package:puzzlerush/ui/widgets/answer_card.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/secondary_button.dart';
import 'package:puzzlerush/ui/widgets/victory_celebration.dart';

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

Timer _unusedTicker(Duration period, void Function() onTick) => _IdleTimer();

Future<void> _openMode(
  WidgetTester tester,
  GameController controller,
  GameModeConfig mode,
) async {
  await tester.pumpWidget(PuzzleRushApp(gameController: controller));
  final navContext = tester.element(find.widgetWithText(PrimaryButton, 'Play'));
  Navigator.pushNamed(navContext, AppRoutes.gameplay, arguments: mode);
  await tester.pumpAndSettle();
}

Future<void> _completePuzzleRush(
  WidgetTester tester,
  GameController controller,
) async {
  for (var i = 0; i < 10; i++) {
    final answer = controller.state.puzzle!.answer;
    await tester.tap(find.widgetWithText(AnswerCard, '$answer'));
    await tester.pump();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Continue'));
    await tester.pump();
  }
  await tester.pump();
}

void main() {
  test('only roundsCompleted is a victory', () {
    GameState state(GameOverReason reason) {
      return GameState(
        mode: GameModeConfig.puzzleRush,
        phase: GamePhase.gameOver,
        round: 10,
        score: 100,
        comboStreak: 0,
        bestCombo: 1,
        correctCount: 1,
        attemptedCount: 1,
        gameOverReason: reason,
      );
    }

    expect(
      shouldCelebrateVictory(state(GameOverReason.roundsCompleted)),
      isTrue,
    );
    expect(
      shouldCelebrateVictory(state(GameOverReason.livesDepleted)),
      isFalse,
    );
    expect(shouldCelebrateVictory(state(GameOverReason.timeExpired)), isFalse);
  });

  testWidgets('Puzzle Rush completion persists then celebrates', (
    tester,
  ) async {
    final persisted = <GameState>[];
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(4)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      PuzzleRushApp(
        gameController: controller,
        onRunFinished: (snapshot, {ownerKey = 'guest'}) async {
          persisted.add(snapshot);
        },
      ),
    );
    final navContext = tester.element(
      find.widgetWithText(PrimaryButton, 'Play'),
    );
    Navigator.pushNamed(
      navContext,
      AppRoutes.gameplay,
      arguments: GameModeConfig.puzzleRush,
    );
    await tester.pumpAndSettle();
    await _completePuzzleRush(tester, controller);

    expect(persisted, hasLength(1));
    expect(persisted.single.gameOverReason, GameOverReason.roundsCompleted);
    expect(find.text('YOU DID IT!'), findsOneWidget);
    expect(find.text('All 10 missions completed!'), findsOneWidget);
    expect(find.text('Puzzle Rush complete'), findsNothing);

    await tester.tap(find.widgetWithText(SecondaryButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(find.text('YOU DID IT!'), findsNothing);
    expect(find.text('Puzzle Rush complete'), findsOneWidget);
  });

  testWidgets('reduced motion skips the celebration overlay', (tester) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(5)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: PuzzleRushApp(gameController: controller),
      ),
    );
    final navContext = tester.element(
      find.widgetWithText(PrimaryButton, 'Play'),
    );
    Navigator.pushNamed(
      navContext,
      AppRoutes.gameplay,
      arguments: GameModeConfig.puzzleRush,
    );
    await tester.pumpAndSettle();
    await _completePuzzleRush(tester, controller);
    await tester.pumpAndSettle();

    expect(find.text('YOU DID IT!'), findsNothing);
    expect(find.text('Puzzle Rush complete'), findsOneWidget);
  });

  testWidgets('running out of time is not a victory', (tester) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(6)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);
    await _openMode(tester, controller, GameModeConfig.puzzleRush);
    while (controller.state.phase != GamePhase.gameOver) {
      controller.handleTick();
    }
    await tester.pumpAndSettle();
    expect(controller.state.gameOverReason, GameOverReason.timeExpired);
    expect(find.text('YOU DID IT!'), findsNothing);
    expect(find.text('Time is up'), findsOneWidget);
  });

  testWidgets('manual exit does not celebrate', (tester) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(7)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);
    await _openMode(tester, controller, GameModeConfig.puzzleRush);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit to Home'));
    await tester.pumpAndSettle();
    expect(find.text('YOU DID IT!'), findsNothing);
    expect(find.text('Welcome,'), findsOneWidget);
  });
}
