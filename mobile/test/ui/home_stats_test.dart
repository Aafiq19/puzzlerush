import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/state/profile_controller.dart';

void main() {
  testWidgets('home shows persisted name and statistics', (tester) async {
    final profile = ProfileController.memory(
      displayName: 'Aafiq',
      results: [
        GameResult(
          id: '1',
          mode: GameModeId.puzzleRush,
          score: 825,
          correct: 6,
          attempted: 6,
          bestCombo: 6,
          endedAt: DateTime.utc(2026, 1, 1),
        ),
      ],
    );
    await profile.load();
    addTearDown(profile.dispose);

    await tester.pumpWidget(PuzzleRushApp(profileController: profile));
    await tester.pump();

    expect(find.text('Aafiq'), findsWidgets);
    expect(find.text('Playing as a guest'), findsOneWidget);
    expect(find.text('Best score'), findsNothing);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('You'), findsOneWidget);
    expect(find.text('825'), findsWidgets);
    expect(find.text('6'), findsOneWidget);
  });
}
