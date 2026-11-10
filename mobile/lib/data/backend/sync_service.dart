import '../../domain/game_mode.dart';
import '../../domain/game_result.dart';
import '../../domain/owner_keys.dart';
import 'auth_repository.dart';
import 'backend_api_client.dart';
import 'backend_api_error.dart';
import 'pending_sync_repository.dart';

class SyncService {
  SyncService({
    required PendingSyncRepository pending,
    required BackendApiClient api,
    required AuthRepository auth,
    this.onUnauthorized,
  }) : _pending = pending,
       _api = api,
       _auth = auth;

  final PendingSyncRepository _pending;
  final BackendApiClient _api;
  final AuthRepository _auth;
  final void Function()? onUnauthorized;
  var _flushing = false;

  Future<void> onGameOver(GameResult result) async {
    if (result.mode == GameModeId.practice) {
      return;
    }
    if (result.ownerKey == OwnerKeys.guest) {
      return;
    }
    await _pending.enqueue(result);
    await flush();
  }

  Future<void> flush() async {
    if (_flushing) {
      return;
    }
    _flushing = true;
    try {
      final session = await _auth.readSession();
      if (session == null) {
        return;
      }
      final ownerKey = OwnerKeys.fromUsername(session.username);
      for (final result in await _pending.pending(ownerKey: ownerKey)) {
        if (result.ownerKey != ownerKey || result.ownerKey == OwnerKeys.guest) {
          continue;
        }
        try {
          await _api.submitResult(result, token: session.token);
          await _pending.markSynced(result.id);
        } on BackendApiError catch (error) {
          if (error.code == BackendApiErrorCode.rejected) {
            await _pending.markRejected(result.id);
            continue;
          }
          if (error.code == BackendApiErrorCode.unauthorized) {
            await _auth.clear();
            onUnauthorized?.call();
            return;
          }
          await _pending.bumpAttempts(result.id);
          return;
        }
      }
    } finally {
      _flushing = false;
    }
  }
}
