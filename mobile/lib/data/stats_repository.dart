import '../domain/game_level.dart';
import '../domain/game_mode.dart';
import '../domain/game_result.dart';
import '../domain/owner_keys.dart';

abstract class StatsRepository {
  Future<String> displayName({required String ownerKey});
  Future<void> setDisplayName(String name, {required String ownerKey});
  Future<void> insertResult(GameResult result);
  Future<int> bestScore({required String ownerKey});
  Future<int> gamesPlayed({required String ownerKey});
  Future<int> bestCombo({required String ownerKey});
  Future<List<GameResult>> recentResults({
    required String ownerKey,
    int limit = 10,
  });
  Future<List<GameResult>> allResults({required String ownerKey});
  Future<void> deleteResults({required String ownerKey});
  Future<List<LevelProgress>> levelProgress({required String ownerKey});
  Future<void> recordLevelAttempt({
    required String ownerKey,
    required int level,
    required int score,
    required bool completed,
  });
  Future<bool> hapticsEnabled();
  Future<void> setHapticsEnabled(bool value);
  Future<bool> reduceMotion();
  Future<void> setReduceMotion(bool value);
  Future<bool> musicEnabled();
  Future<void> setMusicEnabled(bool value);
  Future<bool> sfxEnabled();
  Future<void> setSfxEnabled(bool value);
}

class MemoryStatsRepository implements StatsRepository {
  MemoryStatsRepository({
    String displayName = 'Guest',
    List<GameResult>? results,
  }) : _results = List<GameResult>.from(results ?? const []) {
    _displayNames[OwnerKeys.guest] = displayName;
  }

  final Map<String, String> _displayNames = {};
  final List<GameResult> _results;
  final List<LevelProgress> _levelProgress = [];
  final List<String> _levelOwners = [];
  var _haptics = true;
  var _reduceMotion = false;
  var _music = true;
  var _sfx = true;

  @override
  Future<String> displayName({required String ownerKey}) async {
    final saved = _displayNames[ownerKey];
    if (saved == null || saved.trim().isEmpty) {
      return OwnerKeys.fallbackDisplayName(ownerKey);
    }
    return saved;
  }

  @override
  Future<void> setDisplayName(String name, {required String ownerKey}) async {
    final trimmed = name.trim();
    _displayNames[ownerKey] = trimmed.isEmpty
        ? OwnerKeys.fallbackDisplayName(ownerKey)
        : trimmed;
  }

  @override
  Future<void> insertResult(GameResult result) async {
    _results.add(result);
  }

  Iterable<GameResult> _owned(String ownerKey) =>
      _results.where((result) => result.ownerKey == ownerKey);

  @override
  Future<int> bestScore({required String ownerKey}) async {
    final scores = _owned(ownerKey).map((r) => r.score);
    if (scores.isEmpty) {
      return 0;
    }
    return scores.reduce((a, b) => a > b ? a : b);
  }

  @override
  Future<int> gamesPlayed({required String ownerKey}) async =>
      _owned(ownerKey).length;

  @override
  Future<int> bestCombo({required String ownerKey}) async {
    final combos = _owned(ownerKey).map((r) => r.bestCombo);
    if (combos.isEmpty) {
      return 0;
    }
    return combos.reduce((a, b) => a > b ? a : b);
  }

  @override
  Future<List<GameResult>> allResults({required String ownerKey}) async =>
      List.unmodifiable(_owned(ownerKey));

  @override
  Future<void> deleteResults({required String ownerKey}) async {
    _results.removeWhere((result) => result.ownerKey == ownerKey);
    for (var i = _levelOwners.length - 1; i >= 0; i--) {
      if (_levelOwners[i] == ownerKey) {
        _levelOwners.removeAt(i);
        _levelProgress.removeAt(i);
      }
    }
    _displayNames.remove(ownerKey);
  }

  @override
  Future<List<LevelProgress>> levelProgress({required String ownerKey}) async {
    final rows = <LevelProgress>[];
    for (var i = 0; i < _levelOwners.length; i++) {
      if (_levelOwners[i] == ownerKey) {
        rows.add(_levelProgress[i]);
      }
    }
    rows.sort((a, b) => a.level.compareTo(b.level));
    return rows;
  }

  @override
  Future<void> recordLevelAttempt({
    required String ownerKey,
    required int level,
    required int score,
    required bool completed,
  }) async {
    final index = _indexOfLevel(ownerKey, level);
    if (index < 0) {
      _levelOwners.add(ownerKey);
      _levelProgress.add(
        LevelProgress(level: level, bestScore: score, completed: completed),
      );
      return;
    }
    final previous = _levelProgress[index];
    _levelProgress[index] = LevelProgress(
      level: level,
      bestScore: score > previous.bestScore ? score : previous.bestScore,
      completed: completed || previous.completed,
    );
  }

  int _indexOfLevel(String ownerKey, int level) {
    for (var i = 0; i < _levelOwners.length; i++) {
      if (_levelOwners[i] == ownerKey && _levelProgress[i].level == level) {
        return i;
      }
    }
    return -1;
  }

  @override
  Future<List<GameResult>> recentResults({
    required String ownerKey,
    int limit = 10,
  }) async {
    final copy = [..._owned(ownerKey)]
      ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
    return copy.take(limit).toList();
  }

  @override
  Future<bool> hapticsEnabled() async => _haptics;

  @override
  Future<void> setHapticsEnabled(bool value) async {
    _haptics = value;
  }

  @override
  Future<bool> reduceMotion() async => _reduceMotion;

  @override
  Future<void> setReduceMotion(bool value) async {
    _reduceMotion = value;
  }

  @override
  Future<bool> musicEnabled() async => _music;

  @override
  Future<void> setMusicEnabled(bool value) async {
    _music = value;
  }

  @override
  Future<bool> sfxEnabled() async => _sfx;

  @override
  Future<void> setSfxEnabled(bool value) async {
    _sfx = value;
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
