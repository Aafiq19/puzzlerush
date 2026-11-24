import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/app.dart';
import 'package:puzzlerush/ui/widgets/primary_button.dart';

void main() {
  testWidgets('locked levels cannot be selected', (tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    await tester.tap(find.widgetWithText(PrimaryButton, 'Play'));
    await tester.pumpAndSettle();

    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Selected: Level 1 · Puzzle Rush'), findsOneWidget);

    await tester.tap(find.text('Level 2'));
    await tester.pump();

    expect(find.text('Selected: Level 1 · Puzzle Rush'), findsOneWidget);
    expect(find.text('Level 2'), findsOneWidget);
  });
}
