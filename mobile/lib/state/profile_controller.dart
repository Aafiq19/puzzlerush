import 'package:flutter/foundation.dart';

import '../data/stats_repository.dart';
import '../domain/game_level.dart';
import '../domain/game_result.dart';
import '../domain/game_state.dart';
import '../domain/owner_keys.dart';
import '../domain/performance_summary.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._repository);

  factory ProfileController.memory({
    String displayName = 'Guest',
    List<GameResult>? results,
  }) {
    return ProfileController(
      MemoryStatsRepository(displayName: displayName, results: results),
    );
  }

  final StatsRepository _repository;
  LocalStats _stats = const LocalStats();
  PerformanceSummary _summary = const PerformanceSummary(
    gamesPlayed: 0,
    highestScore: 0,
    averageScore: 0,
    accuracy: 0,
    totalCorrect: 0,
    bestCombo: 0,
  );
  List<GameResult> _recent = const [];
  List<GameResult> _history = const [];
  var _loaded = false;
  var _loadGeneration = 0;
  var _ownerKey = OwnerKeys.guest;
  var _completedLevels = <int>{};

  LocalStats get stats => _stats;
  PerformanceSummary get summary => _summary;
  List<GameResult> get recentResults => _recent;
  List<GameResult> get scoreHistory => _history;
  bool get isLoaded => _loaded;
  String get ownerKey => _ownerKey;
  Set<int> get completedLevels => Set.unmodifiable(_completedLevels);

  bool isLevelUnlocked(int level) {
    return GameLevel.isUnlocked(
      level: level,
      completedLevels: _completedLevels,
    );
  }

  Future<void> setActiveOwner(String ownerKey) async {
    if (_ownerKey == ownerKey && _loaded) {
      return;
    }
    _ownerKey = ownerKey;
    await load();
  }

  Future<void> load() async {
    final generation = ++_loadGeneration;
    final owner = _ownerKey;
    final all = await _repository.allResults(ownerKey: owner);
    final displayName = await _repository.displayName(ownerKey: owner);
    final bestScore = await _repository.bestScore(ownerKey: owner);
    final gamesPlayed = await _repository.gamesPlayed(ownerKey: owner);
    final bestCombo = await _repository.bestCombo(ownerKey: owner);
    final hapticsEnabled = await _repository.hapticsEnabled();
    final reduceMotion = await _repository.reduceMotion();
    final musicEnabled = await _repository.musicEnabled();
    final sfxEnabled = await _repository.sfxEnabled();
    final progress = await _repository.levelProgress(ownerKey: owner);
    final recent = await _repository.recentResults(ownerKey: owner);
    if (generation != _loadGeneration || owner != _ownerKey) {
      return;
    }
    _stats = LocalStats(
      displayName: displayName,
      bestScore: bestScore,
      gamesPlayed: gamesPlayed,
      bestCombo: bestCombo,
      hapticsEnabled: hapticsEnabled,
      reduceMotion: reduceMotion,
      musicEnabled: musicEnabled,
      sfxEnabled: sfxEnabled,
    );
    _summary = PerformanceSummary.fromResults(all);
    _completedLevels = {
      for (final row in progress)
        if (row.completed) row.level,
    };
    _recent = recent;
    _history = all.length > 30 ? all.sublist(all.length - 30) : all;
    _loaded = true;
    notifyListeners();
  }

  Future<void> deleteOwnedResults(String ownerKey) async {
    await _repository.deleteResults(ownerKey: ownerKey);
    if (_ownerKey == ownerKey) {
      await load();
    }
  }

  Future<GameResult> recordRun(GameState state, {String? ownerKey}) async {
    final result = GameResult.fromState(state, ownerKey: ownerKey ?? _ownerKey);
    await _repository.insertResult(result);
    await _repository.recordLevelAttempt(
      ownerKey: result.ownerKey,
      level: GameLevel.clamp(result.level),
      score: result.score,
      completed: GameLevel.completes(
        level: result.level,
        score: result.score,
        mode: result.mode,
      ),
    );
    await load();
    return result;
  }

  Future<void> setDisplayName(String name, {String? ownerKey}) async {
    final owner = ownerKey ?? _ownerKey;
    await _repository.setDisplayName(name, ownerKey: owner);
    if (_ownerKey == owner) {
      await load();
    }
  }

  Future<void> setHapticsEnabled(bool value) async {
    await _repository.setHapticsEnabled(value);
    await load();
  }

  Future<void> setReduceMotion(bool value) async {
    await _repository.setReduceMotion(value);
    await load();
  }

  Future<void> setMusicEnabled(bool value) async {
    await _repository.setMusicEnabled(value);
    await load();
  }

  Future<void> setSfxEnabled(bool value) async {
    await _repository.setSfxEnabled(value);
    await load();
  }
}
