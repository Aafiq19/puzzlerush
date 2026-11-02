import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db.dart';
import 'data/fish/fish_api_client.dart';
import 'data/fish/rescue_cache_dao.dart';
import 'data/fish/rescue_puzzle_repository.dart';
import 'data/sqlite_stats_repository.dart';
import 'state/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final profile = ProfileController(SqliteStatsRepository(db));
  await profile.load();
  runApp(
    PuzzleRushApp(
      profileController: profile,
      rescueSource: RescuePuzzleRepository(
        cache: RescueCacheDao(db),
        client: FishApiClient(),
      ),
    ),
  );
}
