import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db.dart';
import 'data/sqlite_stats_repository.dart';
import 'state/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final profile = ProfileController(SqliteStatsRepository(db));
  await profile.load();
  runApp(PuzzleRushApp(profileController: profile));
}
