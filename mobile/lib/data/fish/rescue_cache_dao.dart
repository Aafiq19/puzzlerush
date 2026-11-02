import 'dart:convert';
import 'dart:typed_data';

import 'package:sqflite/sqflite.dart';

import 'fish_puzzle.dart';

const maxCachedRescuePuzzles = 3;

class RescueCacheDao {
  RescueCacheDao(this._db);

  final Database _db;

  Future<int> count() async {
    final rows = await _db.rawQuery('SELECT COUNT(*) AS v FROM rescue_cache');
    final value = rows.first['v'];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value') ?? 0;
  }

  Future<void> store(FishPuzzle puzzle) async {
    final current = await count();
    if (current >= maxCachedRescuePuzzles) {
      return;
    }
    try {
      await _db.insert('rescue_cache', {
        'image': puzzle.imageBytes,
        'fish': puzzle.fish,
        'chest': puzzle.chest,
        'image_hash': imageHash(puzzle.imageBytes),
        'fetched_at': DateTime.now().toUtc().toIso8601String(),
      });
    } on DatabaseException {
      // Duplicate hash or a full cache from a concurrent insert.
    }
  }

  Future<FishPuzzle?> takeOldest() async {
    return _db.transaction((txn) async {
      final rows = await txn.query(
        'rescue_cache',
        orderBy: 'id ASC',
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }
      final row = rows.first;
      await txn.delete(
        'rescue_cache',
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      final image = row['image'];
      return FishPuzzle(
        imageBytes: image is Uint8List
            ? image
            : Uint8List.fromList(image as List<int>),
        fish: row['fish'] as int,
        chest: row['chest'] as int,
      );
    });
  }
}

String imageHash(Uint8List bytes) {
  final digest = bytes.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  final head = bytes.isEmpty
      ? ''
      : base64.encode(bytes.sublist(0, bytes.length < 16 ? bytes.length : 16));
  return '${bytes.length}:$digest:$head';
}
