/// Wireframe scoring: 100 per correct, +25 on the 2nd in a row, +50 on the 3rd or later.
abstract final class Scoring {
  static const int correctBase = 100;
  static const int secondInRowBonus = 25;
  static const int thirdOrLaterBonus = 50;

  static int comboBonus(int streakAfterCorrect) {
    if (streakAfterCorrect <= 1) {
      return 0;
    }
    if (streakAfterCorrect == 2) {
      return secondInRowBonus;
    }
    return thirdOrLaterBonus;
  }

  static int pointsForCorrect(int streakAfterCorrect) {
    return correctBase + comboBonus(streakAfterCorrect);
  }
}
