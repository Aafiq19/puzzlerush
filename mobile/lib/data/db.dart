import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

const appSchemaVersion = 1;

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
    ),
  );
}
