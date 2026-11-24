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
    final all = await _repository.allResults(ownerKey: _ownerKey);
    _stats = LocalStats(
      displayName: await _repository.displayName(),
      bestScore: await _repository.bestScore(ownerKey: _ownerKey),
      gamesPlayed: await _repository.gamesPlayed(ownerKey: _ownerKey),
      bestCombo: await _repository.bestCombo(ownerKey: _ownerKey),
      hapticsEnabled: await _repository.hapticsEnabled(),
      reduceMotion: await _repository.reduceMotion(),
      musicEnabled: await _repository.musicEnabled(),
      sfxEnabled: await _repository.sfxEnabled(),
    );
    _summary = PerformanceSummary.fromResults(all);
    final progress = await _repository.levelProgress(ownerKey: _ownerKey);
    _completedLevels = {
      for (final row in progress)
        if (row.completed) row.level,
    };
    _recent = await _repository.recentResults(ownerKey: _ownerKey);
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

  Future<void> setDisplayName(String name) async {
    await _repository.setDisplayName(name);
    await load();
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
