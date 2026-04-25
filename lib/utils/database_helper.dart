// lib/utils/database_helper.dart

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Database? _db;

  static Future<Database> get database async {
    _db ??= await _open();
    return _db!;
  }

  static Future<Database> _open() async {
    final dir = await getApplicationSupportDirectory();
    final dbPath = p.join(dir.path, 'task_manager.db');

    return openDatabase(
      dbPath,
      version: 1,
      onCreate: _onCreate,
    );
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS goals (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        deadline   TEXT,
        category   TEXT,
        memo       TEXT,
        color_label TEXT   NOT NULL DEFAULT '#1A56A0',
        created_at TEXT    NOT NULL,
        updated_at TEXT    NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tasks (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id        INTEGER NOT NULL REFERENCES goals(id),
        title          TEXT    NOT NULL,
        task_type      TEXT    NOT NULL,
        start_date     TEXT,
        end_date       TEXT,
        deadline_date  TEXT,
        status         TEXT    NOT NULL DEFAULT 'todo',
        priority       TEXT    NOT NULL DEFAULT 'medium',
        memo           TEXT,
        gcal_event_id  TEXT,
        created_at     TEXT    NOT NULL,
        updated_at     TEXT    NOT NULL
      )
    ''');
  }
}
