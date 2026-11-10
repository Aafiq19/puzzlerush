import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/state/profile_controller.dart';

void main() {
  testWidgets('progress fits a narrow screen with large scores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final profile = ProfileController.memory(
      results: [
        GameResult(
          id: '1',
          mode: GameModeId.survival,
          score: 999999,
          correct: 80,
          attempted: 90,
          bestCombo: 12,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
        GameResult(
          id: '2',
          mode: GameModeId.puzzleRush,
          score: 888888,
          correct: 70,
          attempted: 80,
          bestCombo: 10,
          endedAt: DateTime.utc(2026, 1, 2),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Highest score'), findsOneWidget);
    expect(find.text('999999'), findsWidgets);
    expect(find.text('Score over time'), findsOneWidget);
    expect(find.text('By mode'), findsOneWidget);
    expect(find.text('Games played in each mode'), findsOneWidget);
  });
}
