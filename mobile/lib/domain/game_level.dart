import 'game_mode.dart';

/// Difficulty preset layered on the existing modes.
///
/// Level 1 matches the original round-by-round generator. Higher levels
/// start harder. Mode rules (lives, timers, round caps, rescue) stay put.
abstract final class GameLevel {
  static const minLevel = 1;
  static const maxLevel = 5;

  static int clamp(int level) {
    if (level < minLevel) {
      return minLevel;
    }
    if (level > maxLevel) {
      return maxLevel;
    }
    return level;
  }

  static String label(int level) => 'Level ${clamp(level)}';

  static String summary(int level) {
    return switch (clamp(level)) {
      1 =>
        'Addition and subtraction first. Harder operations appear as the run continues.',
      2 => 'Multiplication can appear from the first puzzle.',
      3 => 'Every operation can appear from the first puzzle.',
      4 => 'Every operation, with larger numbers on every puzzle.',
      _ => 'The largest numbers, and every operation from the start.',
    };
  }

  /// Score a finished Puzzle Rush or Survival run must reach to clear [level].
  static int completionScore(int level) {
    return switch (clamp(level)) {
      1 => 300,
      2 => 400,
      3 => 500,
      4 => 600,
      _ => 700,
    };
  }

  static bool isRanked(GameModeId mode) {
    return mode == GameModeId.puzzleRush || mode == GameModeId.survival;
  }

  static bool completes({
    required int level,
    required int score,
    required GameModeId mode,
  }) {
    if (!isRanked(mode)) {
      return false;
    }
    return score >= completionScore(level);
  }

  /// Level 1 is always open. Each later level opens when the previous one
  /// has been cleared by this owner.
  static bool isUnlocked({
    required int level,
    required Set<int> completedLevels,
  }) {
    if (level <= minLevel) {
      return true;
    }
    if (level > maxLevel) {
      return false;
    }
    return completedLevels.contains(level - 1);
  }
}

class LevelProgress {
  const LevelProgress({
    required this.level,
    required this.bestScore,
    required this.completed,
  });

  final int level;
  final int bestScore;
  final bool completed;
}

/// Mode plus level passed through the play route.
class PlaySelection {
  const PlaySelection({required this.mode, this.level = GameLevel.minLevel});

  final GameModeConfig mode;
  final int level;
}
