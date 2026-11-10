import 'game_mode.dart';
import 'game_result.dart';

class ModeBreakdown {
  const ModeBreakdown({
    required this.mode,
    required this.games,
    required this.best,
    required this.accuracy,
  });

  final GameModeId mode;
  final int games;
  final int best;
  final int accuracy;
}

class PerformanceSummary {
  const PerformanceSummary({
    required this.gamesPlayed,
    required this.highestScore,
    required this.averageScore,
    required this.accuracy,
    required this.totalCorrect,
    required this.bestCombo,
    this.bestMode,
    this.breakdowns = const [],
  });

  final int gamesPlayed;
  final int highestScore;
  final int averageScore;
  final int accuracy;
  final int totalCorrect;
  final int bestCombo;
  final GameModeId? bestMode;
  final List<ModeBreakdown> breakdowns;

  static PerformanceSummary fromResults(List<GameResult> results) {
    if (results.isEmpty) {
      return const PerformanceSummary(
        gamesPlayed: 0,
        highestScore: 0,
        averageScore: 0,
        accuracy: 0,
        totalCorrect: 0,
        bestCombo: 0,
      );
    }
    var totalScore = 0;
    var totalCorrect = 0;
    var totalAttempted = 0;
    var highest = 0;
    var bestCombo = 0;
    final byMode = <GameModeId, List<GameResult>>{};
    for (final result in results) {
      totalScore += result.score;
      totalCorrect += result.correct;
      totalAttempted += result.attempted;
      if (result.score > highest) {
        highest = result.score;
      }
      if (result.bestCombo > bestCombo) {
        bestCombo = result.bestCombo;
      }
      byMode.putIfAbsent(result.mode, () => []).add(result);
    }
    final breakdowns = [
      for (final entry in byMode.entries)
        ModeBreakdown(
          mode: entry.key,
          games: entry.value.length,
          best: entry.value.fold(0, (m, r) => r.score > m ? r.score : m),
          accuracy: _accuracy(
            entry.value.fold(0, (s, r) => s + r.correct),
            entry.value.fold(0, (s, r) => s + r.attempted),
          ),
        ),
    ]..sort((a, b) => b.best.compareTo(a.best));
    return PerformanceSummary(
      gamesPlayed: results.length,
      highestScore: highest,
      averageScore: (totalScore / results.length).round(),
      accuracy: _accuracy(totalCorrect, totalAttempted),
      totalCorrect: totalCorrect,
      bestCombo: bestCombo,
      bestMode: breakdowns.first.mode,
      breakdowns: breakdowns,
    );
  }

  static int _accuracy(int correct, int attempted) {
    if (attempted <= 0) {
      return 0;
    }
    return ((correct / attempted) * 100).round();
  }
}
