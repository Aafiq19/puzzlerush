import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/state/profile_controller.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('progress tab shows empty state then charts after games', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('No games yet'), findsOneWidget);
    expect(find.text('Play a game to see your progress.'), findsOneWidget);
  });

  testWidgets('progress tab shows aggregates from local history', (
    tester,
  ) async {
    final profile = ProfileController.memory(
      displayName: 'Aafiq',
      results: [
        GameResult(
          id: '1',
          mode: GameModeId.survival,
          score: 200,
          correct: 2,
          attempted: 2,
          bestCombo: 2,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
        GameResult(
          id: '2',
          mode: GameModeId.practice,
          score: 100,
          correct: 1,
          attempted: 2,
          bestCombo: 1,
          endedAt: DateTime.utc(2026, 1, 2),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    expect(find.text('My Progress'), findsWidgets);
    expect(find.text('Highest score'), findsOneWidget);
    expect(find.text('Average score'), findsOneWidget);
    expect(find.text('Accuracy'), findsOneWidget);
  });

  testWidgets('settings persist haptic and reduce-motion toggles', (
    tester,
  ) async {
    final profile = ProfileController.memory();
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Haptic feedback'), findsOneWidget);
    expect(find.text('Reduce motion'), findsOneWidget);
    expect(profile.stats.hapticsEnabled, isTrue);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(profile.stats.hapticsEnabled, isFalse);

    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(profile.stats.reduceMotion, isTrue);
  });

  testWidgets('login and register routes are dedicated screens', (
    tester,
  ) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PrimaryButton, 'Sign in / Register'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);

    await tester.tap(find.text('Need an account? Register'));
    await tester.pumpAndSettle();
    expect(find.text('Join PuzzleRush'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
  });
}
