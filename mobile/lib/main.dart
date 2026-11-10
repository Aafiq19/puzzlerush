import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'data/backend/auth_repository.dart';
import 'data/backend/backend_api_client.dart';
import 'data/backend/pending_sync_repository.dart';
import 'data/backend/sync_service.dart';
import 'data/backend/token_store.dart';
import 'data/db.dart';
import 'data/fish/fish_api_client.dart';
import 'data/fish/rescue_cache_dao.dart';
import 'data/fish/rescue_puzzle_repository.dart';
import 'data/sqlite_stats_repository.dart';
import 'state/auth_controller.dart';
import 'state/profile_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final api = BackendApiClient();
  final authRepo = AuthRepository(api: api, store: SecureTokenStore());
  final auth = AuthController(authRepo);
  await auth.load();
  final sync = SyncService(
    pending: PendingSyncRepository(db),
    api: api,
    auth: authRepo,
    onUnauthorized: auth.handleUnauthorized,
  );
  Connectivity().onConnectivityChanged.listen((results) {
    final online = results.any((result) => result != ConnectivityResult.none);
    if (online) {
      unawaited(sync.flush());
    }
  });
  unawaited(sync.flush());
  final profile = ProfileController(SqliteStatsRepository(db));
  await profile.setActiveOwner(auth.ownerKey);
  runApp(
    PuzzleRushApp(
      profileController: profile,
      authController: auth,
      syncService: sync,
      backendClient: api,
      rescueSource: RescuePuzzleRepository(
        cache: RescueCacheDao(db),
        client: FishApiClient(),
      ),
    ),
  );
}
