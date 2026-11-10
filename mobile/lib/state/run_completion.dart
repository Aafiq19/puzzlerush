import '../domain/game_state.dart';

/// Persists a finished run and optionally queues upload.
/// Wired in [PuzzleRushApp] so gameplay UI does not import sync types.
typedef RunCompletionHandler =
    Future<void> Function(GameState snapshot, {String ownerKey});
