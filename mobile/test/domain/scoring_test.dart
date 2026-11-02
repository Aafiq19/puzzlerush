import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/scoring.dart';

void main() {
  test('first correct answer is 100 with no combo bonus', () {
    expect(Scoring.pointsForCorrect(1), 100);
    expect(Scoring.comboBonus(1), 0);
  });

  test('second in a row adds 25', () {
    expect(Scoring.pointsForCorrect(2), 125);
  });

  test('third or later in a row adds 50', () {
    expect(Scoring.pointsForCorrect(3), 150);
    expect(Scoring.pointsForCorrect(6), 150);
  });
}
