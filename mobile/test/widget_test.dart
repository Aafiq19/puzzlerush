import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/core/routing/app_routes.dart';
import 'package:puzzlerush/data/api/backend_api_client.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';
import 'package:puzzlerush/ui/widgets/rush_backdrop.dart';

void main() {
  testWidgets('home shows guest dashboard and play', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());

    expect(find.text('Welcome,'), findsOneWidget);
    expect(find.text('Guest'), findsOneWidget);
    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.text('Best score'), findsNothing);
    expect(find.widgetWithText(PrimaryButton, 'Play'), findsOneWidget);
    expect(find.text('Progress is saved on this device.'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(RushBackdrop), findsWidgets);
  });

  testWidgets('play opens mode selection then instructions for Survival', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();

    expect(find.text('How would you like to play?'), findsOneWidget);
    expect(find.text('Selected: Level 1 · Puzzle Rush'), findsOneWidget);

    await tester.ensureVisible(find.text('Survival'));
    await tester.tap(find.text('Survival'));
    await tester.pump();

    expect(find.text('Selected: Level 1 · Survival'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Survival'), findsWidgets);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('20s / puzzle'), findsOneWidget);
    expect(find.text('Start Game'), findsOneWidget);
  });

  testWidgets('start game opens gameplay for selected mode', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Practice'));
    await tester.tap(find.text('Practice'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('No timer'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);

    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.text('Choose the correct answer'), findsOneWidget);
    expect(find.textContaining('Practice  ·  Round 1'), findsOneWidget);
  });

  testWidgets('back from mode select returns home', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());

    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome,'), findsOneWidget);
  });

  testWidgets('explore opens leaderboard and profile', (tester) async {
    await tester.pumpWidget(
      PuzzleRushApp(
        backendClient: BackendApiClient(
          httpClient: MockClient(
            (_) async => http.Response('{"mode":"survival","entries":[]}', 200),
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Leaderboard'));
    await tester.tap(find.text('Leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('Ranks'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Save name'), findsOneWidget);
  });

  testWidgets('named game-over route is registered', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    final context = tester.element(find.widgetWithText(PrimaryButton, 'Play'));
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
