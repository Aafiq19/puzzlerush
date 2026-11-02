/// Static mode configuration only. Gameplay rules belong in the engine (Step 3).
enum GameModeId { puzzleRush, survival, practice }

class GameModeConfig {
  const GameModeConfig({
    required this.id,
    required this.name,
    required this.shortDescription,
    required this.inspectHint,
    required this.livesHint,
    required this.clockHint,
    this.startingLives,
    this.timeLimitSeconds,
    this.timeIsPerPuzzle = false,
    this.roundLimit,
  });

  final GameModeId id;
  final String name;
  final String shortDescription;
  final String inspectHint;
  final String livesHint;
  final String clockHint;
  final int? startingLives;
  final int? timeLimitSeconds;
  final bool timeIsPerPuzzle;
  final int? roundLimit;

  String get livesDisplay {
    if (startingLives == null) {
      return 'None';
    }
    return '$startingLives';
  }

  String get timeDisplay {
    if (timeLimitSeconds == null) {
      return 'No timer';
    }
    if (timeIsPerPuzzle) {
      return '${timeLimitSeconds}s / puzzle';
    }
    return '$timeLimitSeconds sec';
  }

  static const puzzleRush = GameModeConfig(
    id: GameModeId.puzzleRush,
    name: 'Puzzle Rush',
    shortDescription:
        'Race the clock. Solve up to 10 math puzzles in 90 seconds.',
    inspectHint:
        'Read the question, then choose one of four answers.',
    livesHint:
        'A wrong answer costs one life and resets your combo. Lose your last life and you can try one rescue challenge.',
    clockHint:
        'Finish 10 rounds before time runs out. The game also ends at zero lives.',
    startingLives: 3,
    timeLimitSeconds: 90,
    roundLimit: 10,
  );

  static const survival = GameModeConfig(
    id: GameModeId.survival,
    name: 'Survival',
    shortDescription:
        'Keep solving with limited lives. The game ends when lives run out.',
    inspectHint:
        'Read the question, then choose one of four answers.',
    livesHint:
        'A wrong answer or a timeout costs one life and resets your combo. Lose your last life and you can try one rescue challenge.',
    clockHint: 'Each puzzle has 20 seconds. Zero lives ends the run.',
    startingLives: 3,
    timeLimitSeconds: 20,
    timeIsPerPuzzle: true,
  );

  static const practice = GameModeConfig(
    id: GameModeId.practice,
    name: 'Practice',
    shortDescription: 'Solve at your own pace. No competitive time pressure.',
    inspectHint:
        'Read the question, then choose one of four answers.',
    livesHint: 'Practice has no lives. A wrong answer just resets your combo.',
    clockHint: 'There is no countdown. Exit whenever you are done.',
  );

  static const List<GameModeConfig> all = [puzzleRush, survival, practice];

  static GameModeConfig byId(GameModeId id) {
    return all.firstWhere((mode) => mode.id == id);
  }
}
