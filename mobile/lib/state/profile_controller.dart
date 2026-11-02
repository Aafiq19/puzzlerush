import 'package:flutter/foundation.dart';

import '../data/stats_repository.dart';
import '../domain/game_result.dart';
import '../domain/game_state.dart';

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
  var _loaded = false;

  LocalStats get stats => _stats;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    _stats = LocalStats(
      displayName: await _repository.displayName(),
      bestScore: await _repository.bestScore(),
      gamesPlayed: await _repository.gamesPlayed(),
      bestCombo: await _repository.bestCombo(),
    );
    _loaded = true;
    notifyListeners();
  }

  Future<GameResult> recordRun(GameState state) async {
    final result = GameResult.fromState(state);
    await _repository.insertResult(result);
    await load();
    return result;
  }

  Future<void> setDisplayName(String name) async {
    await _repository.setDisplayName(name);
    await load();
  }
}
