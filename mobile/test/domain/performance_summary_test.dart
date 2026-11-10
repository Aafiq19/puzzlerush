import 'package:flutter_test/flutter_test.dart';
import 'package:puzzlerush/domain/game_mode.dart';
import 'package:puzzlerush/domain/game_result.dart';
import 'package:puzzlerush/domain/performance_summary.dart';

void main() {
  test('empty history yields zeros', () {
    final summary = PerformanceSummary.fromResults(const []);
    expect(summary.gamesPlayed, 0);
    expect(summary.highestScore, 0);
    expect(summary.averageScore, 0);
    expect(summary.accuracy, 0);
    expect(summary.bestMode, isNull);
  });

  test('aggregates scores, accuracy, and strongest mode', () {
    final summary = PerformanceSummary.fromResults([
      GameResult(
        id: '1',
        mode: GameModeId.practice,
        score: 100,
        correct: 1,
        attempted: 2,
        bestCombo: 1,
        endedAt: DateTime.utc(2026, 1, 1),
      ),
      GameResult(
        id: '2',
        mode: GameModeId.survival,
        score: 400,
        correct: 3,
        attempted: 3,
        bestCombo: 3,
        endedAt: DateTime.utc(2026, 1, 2),
      ),
    ]);
    expect(summary.gamesPlayed, 2);
    expect(summary.highestScore, 400);
    expect(summary.averageScore, 250);
    expect(summary.accuracy, 80);
    expect(summary.totalCorrect, 4);
    expect(summary.bestCombo, 3);
    expect(summary.bestMode, GameModeId.survival);
    expect(summary.breakdowns, hasLength(2));
  });
}
