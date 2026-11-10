import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/data/fish/fish_puzzle.dart';
import 'package:puzzlerush/data/fish/rescue_puzzle_repository.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_state.dart';
import 'package:puzzlerush/domain/math_puzzle_generator.dart';
import 'package:puzzlerush/state/game_controller.dart';
import 'package:puzzlerush/state/rescue_controller.dart';
import 'package:puzzlerush/ui/screens/rescue_screen.dart';
import 'package:puzzlerush/ui/widgets/answer_card.dart';
import 'package:provider/provider.dart';

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

class _FakeSource implements RescuePuzzleSource {
  _FakeSource(this.puzzle);

  final FishPuzzle? puzzle;

  @override
  Future<void> prefetch() async {}

  @override
  Future<FishPuzzle> takePuzzle() async {
    final value = puzzle;
    if (value == null) {
      throw Exception('unavailable');
    }
    return value;
  }
}

FishPuzzle fixturePuzzle() {
  final json =
      jsonDecode(
            File('test/fixtures/fish/valid_puzzle.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  return FishPuzzle(
    imageBytes: Uint8List.fromList(base64.decode(json['question'] as String)),
    fish: json['fish'] as int,
    chest: json['chest'] as int,
  );
}

GameController _controller() {
  return GameController(
    generator: MathPuzzleGenerator(random: Random(2)),
    tickerFactory: (period, onTick) => _IdleTimer(),
  );
}

Future<void> _openSurvival(
  WidgetTester tester,
  GameController controller,
) async {
  final navContext = tester.element(find.text('Welcome,'));
  Navigator.pushNamed(
    navContext,
    AppRoutes.gameplay,
    arguments: GameModeConfig.survival,
  );
  await tester.pumpAndSettle();
}

void _missThree(GameController controller) {
  for (var i = 0; i < 3; i++) {
    final wrong = controller.state.puzzle!.options.firstWhere(
      (n) => n != controller.state.puzzle!.answer,
    );
    controller.selectAnswer(wrong);
    controller.continueAfterFeedback();
  }
}

void main() {
  testWidgets('declining last-life rescue goes to game over', (tester) async {
    final controller = _controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      PuzzleRushApp(
        gameController: controller,
        rescueTickerFactory: (period, onTick) => _IdleTimer(),
      ),
    );
    await _openSurvival(tester, controller);
    _missThree(controller);
    await tester.pumpAndSettle();

    expect(find.text('Rescue challenge'), findsOneWidget);
    await tester.tap(find.text('End run'));
    await tester.pumpAndSettle();
    expect(find.text('Out of lives'), findsOneWidget);
  });

  testWidgets('unavailable rescue ends the run', (tester) async {
    final controller = _controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      PuzzleRushApp(
        gameController: controller,
        rescueSource: _FakeSource(null),
        rescueTickerFactory: (period, onTick) => _IdleTimer(),
      ),
    );
    await _openSurvival(tester, controller);
    _missThree(controller);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take rescue'));
    await tester.pumpAndSettle();

    expect(find.text('Rescue is unavailable'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Out of lives'), findsOneWidget);
  });

  testWidgets('a correct rescue restores one life', (tester) async {
    final controller = _controller();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      PuzzleRushApp(
        gameController: controller,
        rescueSource: _FakeSource(fixturePuzzle()),
        rescueTickerFactory: (period, onTick) => _IdleTimer(),
      ),
    );
    await _openSurvival(tester, controller);
    _missThree(controller);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take rescue'));
    await tester.pump();
    await tester.pump();
    final rescue = tester
        .element(find.byType(RescueScreen))
        .read<RescueController>();
    rescue.markImageReady();
    await tester.pump();

    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(find.textContaining('shared equally'), findsOneWidget);
    await tester.tap(find.widgetWithText(AnswerCard, '2'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(controller.state.phase, GamePhase.awaitingAnswer);
    expect(controller.state.lives, 1);
    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(find.text('Out of lives'), findsNothing);
  });
}
