import 'fish_api_client.dart';
import 'fish_puzzle.dart';
import 'rescue_cache_dao.dart';

abstract class RescuePuzzleSource {
  Future<FishPuzzle> takePuzzle();

  Future<void> prefetch();
}

class RescuePuzzleRepository implements RescuePuzzleSource {
  RescuePuzzleRepository({
    required RescueCacheDao cache,
    required FishApiClient client,
  }) : _cache = cache,
       _client = client;

  final RescueCacheDao _cache;
  final FishApiClient _client;

  @override
  Future<FishPuzzle> takePuzzle() async {
    try {
      return await _client.fetchPuzzle();
    } catch (_) {
      final cached = await _cache.takeOldest();
      if (cached != null) {
        return cached;
      }
      rethrow;
    }
  }

  @override
  Future<void> prefetch() async {
    while (await _cache.count() < maxCachedRescuePuzzles) {
      try {
        await _cache.store(await _client.fetchPuzzle());
      } catch (_) {
        return;
      }
    }
  }
}
