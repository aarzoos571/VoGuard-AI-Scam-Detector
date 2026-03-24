import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class CallHistoryDB {

  static Database? _db;

  static Future<Database> get database async {

    if (_db != null) return _db!;

    final path = join(await getDatabasesPath(), "call_history.db");

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {

        await db.execute('''
        CREATE TABLE calls(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          risk REAL,
          risk_level TEXT,
          transcript TEXT,
          time TEXT
        )
        ''');

      },
    );

    return _db!;
  }

  static Future<void> insertCall(
      double risk, String level, String transcript) async {

    final db = await database;

    await db.insert("calls", {
      "risk": risk,
      "risk_level": level,
      "transcript": transcript,
      "time": DateTime.now().toString()
    });
  }

  static Future<List<Map<String, dynamic>>> getCalls() async {

    final db = await database;

    return await db.query(
      "calls",
      orderBy: "id DESC",
    );

  }

}