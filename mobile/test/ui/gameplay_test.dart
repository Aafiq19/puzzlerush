import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/state/game_controller.dart';
import 'package:puzzlerush/ui/widgets/answer_card.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

Timer _unusedTicker(Duration period, void Function() onTick) => _IdleTimer();

void main() {
  testWidgets('tapping the correct answer shows feedback then continue', (
    tester,
  ) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(1)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(PuzzleRushApp(gameController: controller));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Practice'));
    await tester.tap(find.text('Practice'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(controller.state.puzzle, isNotNull);
    final answer = controller.state.puzzle!.answer;
    expect(
      find.bySemanticsLabel(controller.state.puzzle!.prompt),
      findsOneWidget,
    );
    expect(find.text('Correct answer!'), findsNothing);

    await tester.tap(find.widgetWithText(AnswerCard, '$answer'));
    await tester.pump();

    expect(find.text('Correct answer!'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(controller.state.round, 2);
  });

  testWidgets('incorrect answers use friendly copy and reveal the answer', (
    tester,
  ) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(1)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(PuzzleRushApp(gameController: controller));
    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Practice'));
    await tester.tap(find.text('Practice'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    final answer = controller.state.puzzle!.answer;
    final wrong = controller.state.puzzle!.options.firstWhere(
      (n) => n != answer,
    );
    await tester.tap(find.widgetWithText(AnswerCard, '$wrong'));
    await tester.pump();

    expect(find.text('Not quite!'), findsOneWidget);
    expect(find.text('Give it another try next time!'), findsOneWidget);
    expect(find.text('You chose $wrong.'), findsOneWidget);
    expect(find.text('Correct answer $answer.'), findsOneWidget);
    expect(find.text('Score unchanged. Combo reset.'), findsNothing);
    expect(find.text('Incorrect answer'), findsNothing);
    expect(controller.state.score, 0);
    expect(controller.state.comboStreak, 0);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(controller.state.round, 2);
  });

  testWidgets('reduced motion still shows incorrect copy without hanging', (
    tester,
  ) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(1)),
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
      arguments: GameModeConfig.practice,
    );
    await tester.pumpAndSettle();

    final answer = controller.state.puzzle!.answer;
    final wrong = controller.state.puzzle!.options.firstWhere(
      (n) => n != answer,
    );
    await tester.tap(find.widgetWithText(AnswerCard, '$wrong'));
    await tester.pumpAndSettle();
    expect(find.text('Not quite!'), findsOneWidget);
    expect(find.text('Score unchanged. Combo reset.'), findsNothing);
  });

  testWidgets('game over summary appears after three Survival misses', (
    tester,
  ) async {
    final controller = GameController(
      generator: MathPuzzleGenerator(random: Random(2)),
      tickerFactory: _unusedTicker,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(PuzzleRushApp(gameController: controller));
    final navContext = tester.element(
      find.widgetWithText(PrimaryButton, 'Play'),
    );
    Navigator.pushNamed(
      navContext,
      AppRoutes.gameplay,
      arguments: GameModeConfig.survival,
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      final wrong = controller.state.puzzle!.options.firstWhere(
        (n) => n != controller.state.puzzle!.answer,
      );
      controller.selectAnswer(wrong);
      controller.continueAfterFeedback();
    }
    await tester.pumpAndSettle();
    expect(find.text('Rescue challenge'), findsOneWidget);
    await tester.tap(find.text('End run'));
    await tester.pumpAndSettle();

    expect(find.text('YOU DID IT!'), findsNothing);
    expect(find.text('Out of lives'), findsOneWidget);
    expect(find.text('Play Again'), findsOneWidget);
    expect(find.text('Return Home'), findsOneWidget);
  });
}
