// Fungsi: Membuka dan mengatur tabel database SQLite Habitly.
// Halaman: Tidak ditampilkan langsung; database digunakan oleh repository.
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const schemaVersion = 1;

  AppDatabase({this.factory, this.databasePath});

  final DatabaseFactory? factory;
  final String? databasePath;
  Database? _database;
  Future<Database>? _opening;

  Future<Database> get database {
    if (_database case final database?) return Future.value(database);
    return _opening ??= _open();
  }

  Future<Database> _open() async {
    final databaseFactoryInstance = factory ?? databaseFactory;
    final resolvedPath =
        databasePath ?? path.join(await getDatabasesPath(), 'habitly.db');
    final opened = await databaseFactoryInstance.openDatabase(
      resolvedPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: _upgrade,
      ),
    );
    _database = opened;
    return opened;
  }

  Future<void> _createSchema(Database database, int version) async {
    await database.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        category TEXT NOT NULL,
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        start_date TEXT NOT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE habit_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
        weekday INTEGER NOT NULL CHECK(weekday BETWEEN 1 AND 7),
        UNIQUE(habit_id, weekday)
      )
    ''');
    await database.execute('''
      CREATE TABLE habit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
        completion_date TEXT NOT NULL,
        completed_at TEXT NOT NULL,
        UNIQUE(habit_id, completion_date)
      )
    ''');
    await database.execute(
      'CREATE INDEX idx_habit_logs_completion_date '
      'ON habit_logs(completion_date)',
    );
    await database.execute(
      'CREATE INDEX idx_habit_schedules_habit_id '
      'ON habit_schedules(habit_id)',
    );
  }

  Future<void> _upgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < schemaVersion && newVersion >= schemaVersion) {
      await _createSchema(database, newVersion);
    }
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  Future<void> deleteAllData() async {
    final db = await database;
    await db.transaction((transaction) async {
      await transaction.delete('habit_logs');
      await transaction.delete('habit_schedules');
      await transaction.delete('habits');
    });
  }
}
