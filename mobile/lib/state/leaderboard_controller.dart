import 'package:flutter/foundation.dart';

import '../data/backend/backend_api_client.dart';
import '../data/backend/backend_api_error.dart';
import '../domain/game_mode.dart';
import '../domain/leaderboard_entry.dart';

class LeaderboardController extends ChangeNotifier {
  LeaderboardController(this._api);

  final BackendApiClient _api;
  GameModeId mode = GameModeId.survival;
  List<LeaderboardEntry> entries = const [];
  String? error;
  var loading = false;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      entries = await _api.leaderboard(mode);
    } on BackendApiError {
      entries = const [];
      error = 'Could not load the leaderboard.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setMode(GameModeId value) async {
    if (mode == value) {
      return;
    }
    mode = value;
    await load();
  }
}
