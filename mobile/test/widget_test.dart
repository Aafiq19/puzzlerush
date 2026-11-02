import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/domain/game_mode.dart';

void main() {
  testWidgets('home shows guest dashboard and play', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());

    expect(find.text('Welcome back,'), findsOneWidget);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Best score'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Progress is saved on this device.'), findsOneWidget);
  });

  testWidgets('play opens mode selection then instructions for Survival', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();

    expect(find.text('How would you like to play?'), findsOneWidget);
    expect(find.text('Selected mode: Puzzle Rush'), findsOneWidget);

    await tester.tap(find.text('Survival'));
    await tester.pump();

    expect(find.text('Selected mode: Survival'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Survival'), findsWidgets);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('20s / puzzle'), findsOneWidget);
    expect(find.text('Start Game'), findsOneWidget);
  });

  testWidgets('start game opens gameplay placeholder for selected mode', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Practice'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('No timer'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);

    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.text('Practice  ·  Placeholder'), findsOneWidget);
    expect(find.text('Puzzle image\nComing in a later step'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
  });

  testWidgets('back from mode select returns home', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back,'), findsOneWidget);
  });

  testWidgets('explore opens leaderboard and profile placeholders', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Online rankings connect in a later step.'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('You'), findsOneWidget);
    expect(
      find.text('Saved statistics and account status arrive in later steps.'),
      findsOneWidget,
    );
  });

  testWidgets('named game-over route is registered', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    final context = tester.element(find.text('Play'));
    Navigator.pushNamed(context, AppRoutes.gameOver);
    await tester.pumpAndSettle();
    expect(find.text('Run complete'), findsOneWidget);
  });

  test('mode configs match the wireframe and agreed assumptions', () {
    expect(GameModeConfig.puzzleRush.startingLives, 3);
    expect(GameModeConfig.puzzleRush.timeLimitSeconds, 90);
    expect(GameModeConfig.puzzleRush.roundLimit, 10);
    expect(GameModeConfig.survival.timeIsPerPuzzle, isTrue);
    expect(GameModeConfig.survival.timeDisplay, '20s / puzzle');
    expect(GameModeConfig.practice.startingLives, isNull);
    expect(GameModeConfig.practice.timeDisplay, 'No timer');
  });
}
