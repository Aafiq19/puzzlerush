import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const appSchemaVersion = 2;

Future<void> createAppSchema(Database db, int version) async {
  await db.execute('''
    CREATE TABLE game_results (
      id TEXT PRIMARY KEY,
      mode TEXT NOT NULL,
      score INTEGER NOT NULL,
      correct INTEGER NOT NULL,
      attempted INTEGER NOT NULL,
      best_combo INTEGER NOT NULL,
      ended_at TEXT NOT NULL
    )
  ''');
  await db.execute('''
    CREATE TABLE local_profile (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
  await db.insert('local_profile', {
    'key': 'display_name',
    'value': 'Guest',
  });
  await createRescueCacheTable(db);
}

Future<void> upgradeAppSchema(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await createRescueCacheTable(db);
  }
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
  final dbPath = path ?? p.join(await opener.getDatabasesPath(), 'puzzlerush.db');
  return opener.openDatabase(
    dbPath,
    options: OpenDatabaseOptions(
      version: appSchemaVersion,
      onCreate: createAppSchema,
      onUpgrade: upgradeAppSchema,
    ),
  );
}
