import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/schedule.dart';

/// Pembuatan tabel dan operasi CRUD SQLite untuk jadwal.
class DatabaseHelper {
  DatabaseHelper({String? databasePath}) : _customPath = databasePath;

  static final DatabaseHelper instance = DatabaseHelper();

  static const _databaseName = 'myclass_reminder.db';
  static const _databaseVersion = 1;
  static const table = 'schedules';

  final String? _customPath;
  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final path =
        _customPath ?? join(await getDatabasesPath(), _databaseName);
    return openDatabase(
      path,
      version: _databaseVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            course_name TEXT NOT NULL,
            day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
            start_time TEXT NOT NULL,
            end_time TEXT NOT NULL,
            reminder_minutes INTEGER NOT NULL DEFAULT 15,
            notification_enabled INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_schedules_day_time '
          'ON $table (day_of_week, start_time)',
        );
      },
    );
  }

  /// Semua jadwal, diurutkan berdasarkan hari lalu jam mulai.
  Future<List<Schedule>> getAll() async {
    final db = await database;
    final rows = await db.query(
      table,
      orderBy: 'day_of_week ASC, start_time ASC, course_name ASC',
    );
    return rows.map(Schedule.fromMap).toList();
  }

  Future<int> insert(Schedule schedule) async {
    final db = await database;
    final map = schedule.toMap()..remove('id');
    return db.insert(table, map);
  }

  Future<int> update(Schedule schedule) async {
    final db = await database;
    return db.update(
      table,
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    final db = await database;
    await db.delete(table);
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}
