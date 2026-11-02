import '../domain/game_mode.dart';
import '../domain/game_result.dart';

abstract class StatsRepository {
  Future<String> displayName();
  Future<void> setDisplayName(String name);
  Future<void> insertResult(GameResult result);
  Future<int> bestScore();
  Future<int> gamesPlayed();
  Future<int> bestCombo();
}

class MemoryStatsRepository implements StatsRepository {
  MemoryStatsRepository({
    String displayName = 'Guest',
    List<GameResult>? results,
  }) : _displayName = displayName,
       _results = List<GameResult>.from(results ?? const []);

  String _displayName;
  final List<GameResult> _results;

  @override
  Future<String> displayName() async => _displayName;

  @override
  Future<void> setDisplayName(String name) async {
    final trimmed = name.trim();
    _displayName = trimmed.isEmpty ? 'Guest' : trimmed;
  }

  @override
  Future<void> insertResult(GameResult result) async {
    _results.add(result);
  }

  @override
  Future<int> bestScore() async {
    if (_results.isEmpty) {
      return 0;
    }
    return _results.map((r) => r.score).reduce((a, b) => a > b ? a : b);
  }

  @override
  Future<int> gamesPlayed() async => _results.length;

  @override
  Future<int> bestCombo() async {
    if (_results.isEmpty) {
      return 0;
    }
    return _results.map((r) => r.bestCombo).reduce((a, b) => a > b ? a : b);
  }
}

String modeToColumn(GameModeId id) => id.name;

String modeToApi(GameModeId id) {
  return switch (id) {
    GameModeId.puzzleRush => 'puzzle_rush',
    GameModeId.survival => 'survival',
    GameModeId.practice => 'practice',
  };
}

GameModeId modeFromApi(String value) {
  return switch (value) {
    'puzzle_rush' => GameModeId.puzzleRush,
    'survival' => GameModeId.survival,
    _ => GameModeId.practice,
  };
}

GameModeId modeFromColumn(String value) {
  return GameModeId.values.firstWhere(
    (id) => id.name == value,
    orElse: () => GameModeId.practice,
  );
}
