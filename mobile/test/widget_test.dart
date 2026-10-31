import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/main.dart';

void main() {
  testWidgets('shows PuzzleRush placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(const PuzzleRushApp());
    expect(find.text('PuzzleRush'), findsOneWidget);
  });
}
