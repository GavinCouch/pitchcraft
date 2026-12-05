import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

const defaultPracticeTempo = 80;
const practiceTempos = [60, defaultPracticeTempo, 100, 120];

abstract interface class TempoPreferences {
  Future<int> load();
  Future<void> save(int tempo);
}

class SqliteTempoPreferences implements TempoPreferences {
  Database? _database;

  Future<Database> _open() async {
    return _database ??= await openDatabase(
      path.join(await getDatabasesPath(), 'pitchcraft.db'),
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE preferences (id INTEGER PRIMARY KEY, tempo INTEGER NOT NULL)',
      ),
    );
  }

  @override
  Future<int> load() async {
    final db = await _open();
    final rows = await db.query('preferences', where: 'id = ?', whereArgs: [1]);
    final tempo = rows.firstOrNull?['tempo'];
    return tempo is int && practiceTempos.contains(tempo)
        ? tempo
        : defaultPracticeTempo;
  }

  @override
  Future<void> save(int tempo) async {
    final db = await _open();
    await db.insert('preferences', {
      'id': 1,
      'tempo': tempo,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
