import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const appSchemaVersion = 6;

Future<void> createAppSchema(Database db, int version) async {
  await db.execute('''
    CREATE TABLE game_results (
      id TEXT PRIMARY KEY,
      mode TEXT NOT NULL,
      score INTEGER NOT NULL,
      correct INTEGER NOT NULL,
      attempted INTEGER NOT NULL,
      best_combo INTEGER NOT NULL,
      ended_at TEXT NOT NULL,
      rescue_used INTEGER NOT NULL DEFAULT 0,
      owner_key TEXT NOT NULL DEFAULT 'guest',
      level INTEGER NOT NULL DEFAULT 1
    )
  ''');
  await db.execute('''
    CREATE TABLE local_profile (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
  await db.insert('local_profile', {
    'key': 'display_name:guest',
    'value': 'Guest',
  });
  await createRescueCacheTable(db);
  await createPendingSyncTable(db);
  await createLevelProgressTable(db);
}

Future<void> upgradeAppSchema(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2) {
    await createRescueCacheTable(db);
  }
  if (oldVersion < 3) {
    await db.execute(
      'ALTER TABLE game_results ADD COLUMN rescue_used INTEGER NOT NULL DEFAULT 0',
    );
    await createPendingSyncTable(db);
  }
  if (oldVersion < 4) {
    await db.execute(
      "ALTER TABLE game_results ADD COLUMN owner_key TEXT NOT NULL DEFAULT 'guest'",
    );
    if (oldVersion >= 3) {
      await db.execute(
        "ALTER TABLE pending_sync ADD COLUMN owner_key TEXT NOT NULL DEFAULT 'guest'",
      );
    }
  }
  if (oldVersion < 5) {
    if (!await _hasColumn(db, 'game_results', 'level')) {
      await db.execute(
        'ALTER TABLE game_results ADD COLUMN level INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (!await _hasColumn(db, 'pending_sync', 'level')) {
      await db.execute(
        'ALTER TABLE pending_sync ADD COLUMN level INTEGER NOT NULL DEFAULT 1',
      );
    }
    await createLevelProgressTable(db);
  }
  if (oldVersion < 6) {
    await _copyLegacyDisplayName(db);
  }
}

/// The old nickname was one row for the whole device. Copy it onto the guest
/// key only. Account names start as the username until that account edits them.
Future<void> _copyLegacyDisplayName(Database db) async {
  final rows = await db.query(
    'local_profile',
    where: 'key = ?',
    whereArgs: ['display_name'],
    limit: 1,
  );
  if (rows.isEmpty) {
    return;
  }
  final value = rows.first['value'] as String? ?? 'Guest';
  await db.insert('local_profile', {
    'key': 'display_name:guest',
    'value': value,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);
}

Future<void> createPendingSyncTable(Database db) async {
  await db.execute('''
    CREATE TABLE pending_sync (
      client_run_id TEXT PRIMARY KEY,
      mode TEXT NOT NULL,
      score INTEGER NOT NULL,
      correct INTEGER NOT NULL,
      attempted INTEGER NOT NULL,
      best_combo INTEGER NOT NULL,
      rescue_used INTEGER NOT NULL,
      status TEXT NOT NULL,
      attempts INTEGER NOT NULL DEFAULT 0,
      owner_key TEXT NOT NULL DEFAULT 'guest',
      level INTEGER NOT NULL DEFAULT 1
    )
  ''');
}

Future<void> createLevelProgressTable(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS level_progress (
      owner_key TEXT NOT NULL,
      level INTEGER NOT NULL,
      best_score INTEGER NOT NULL,
      completed INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (owner_key, level)
    )
  ''');
}

Future<bool> _hasColumn(Database db, String table, String column) async {
  final info = await db.rawQuery('PRAGMA table_info($table)');
  return info.any((row) => row['name'] == column);
}

Future<void> createRescueCacheTable(Database db) async {
  await db.execute('''
    CREATE TABLE rescue_cache (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      image BLOB NOT NULL,
      fish INTEGER NOT NULL,
      chest INTEGER NOT NULL,
      image_hash TEXT NOT NULL UNIQUE,
      fetched_at TEXT NOT NULL
    )
  ''');
}

Future<Database> openAppDatabase({
  String? path,
  DatabaseFactory? factory,
}) async {
  final opener = factory ?? databaseFactory;
  final dbPath =
      path ?? p.join(await opener.getDatabasesPath(), 'puzzlerush.db');
  return opener.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: appSchemaVersion,
      onCreate: createAppSchema,
      onUpgrade: upgradeAppSchema,
    ),
  );
}
