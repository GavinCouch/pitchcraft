import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

enum PracticeMode {
  melodyPractice('Melody practice'),
  passageRetry('Passage retry'),
  musicalDetective('Musical Detective');

  const PracticeMode(this.label);

  final String label;

  static PracticeMode fromName(String raw) {
    for (final value in PracticeMode.values) {
      if (value.name == raw) return value;
    }
    return PracticeMode.melodyPractice;
  }
}

class PracticeAttemptRecord {
  const PracticeAttemptRecord({
    required this.exerciseId,
    required this.exerciseTitle,
    required this.mode,
    required this.tempoBpm,
    required this.onTargetCount,
    required this.gradedCount,
    required this.completedAtMs,
  });

  factory PracticeAttemptRecord.fromRow(Map<String, Object?> row) {
    return PracticeAttemptRecord(
      exerciseId: row['exercise_id'] as String,
      exerciseTitle: row['exercise_title'] as String,
      mode: PracticeMode.fromName(row['mode'] as String),
      tempoBpm: row['tempo_bpm'] as int,
      onTargetCount: row['on_target_count'] as int,
      gradedCount: row['graded_count'] as int,
      completedAtMs: row['completed_at_ms'] as int,
    );
  }

  final String exerciseId;
  final String exerciseTitle;
  final PracticeMode mode;
  final int tempoBpm;
  final int onTargetCount;
  final int gradedCount;
  final int completedAtMs;

  String get scoreSummary =>
      gradedCount == 0 ? 'Unclear audio' : '$onTargetCount/$gradedCount on target';

  Map<String, Object?> toRow() => {
    'exercise_id': exerciseId,
    'exercise_title': exerciseTitle,
    'mode': mode.name,
    'tempo_bpm': tempoBpm,
    'on_target_count': onTargetCount,
    'graded_count': gradedCount,
    'completed_at_ms': completedAtMs,
  };
}

/// Persists completed Melody Practice and Musical Detective sessions locally without accounts.
abstract interface class PracticeProgressStore {
  Future<List<PracticeAttemptRecord>> loadRecent({int limit = 10});
  Future<void> recordAttempt(PracticeAttemptRecord record);
}

/// SQLite implementation using `sqflite` in its own DB file to avoid schema clashes
/// with Gavin's `pitchcraft.db` tempo preferences table.
class SqlitePracticeProgressStore implements PracticeProgressStore {
  Database? _database;

  Future<Database> _open() async {
    return _database ??= await openDatabase(
      path.join(await getDatabasesPath(), 'pitchcraft_progress.db'),
      version: 1,
      onCreate: (db, _) => db.execute('''
        CREATE TABLE practice_attempts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          exercise_id TEXT NOT NULL,
          exercise_title TEXT NOT NULL,
          mode TEXT NOT NULL,
          tempo_bpm INTEGER NOT NULL,
          on_target_count INTEGER NOT NULL,
          graded_count INTEGER NOT NULL,
          completed_at_ms INTEGER NOT NULL
        )
      '''),
    );
  }

  @override
  Future<List<PracticeAttemptRecord>> loadRecent({int limit = 10}) async {
    final db = await _open();
    final rows = await db.query(
      'practice_attempts',
      orderBy: 'completed_at_ms DESC, id DESC',
      limit: limit,
    );
    return [for (final row in rows) PracticeAttemptRecord.fromRow(row)];
  }

  @override
  Future<void> recordAttempt(PracticeAttemptRecord record) async {
    final db = await _open();
    await db.insert('practice_attempts', record.toRow());
  }
}

/// In-memory progress store used in widget/unit tests and headless previews.
class InMemoryPracticeProgressStore implements PracticeProgressStore {
  InMemoryPracticeProgressStore([List<PracticeAttemptRecord>? initial])
    : _records = List<PracticeAttemptRecord>.of(initial ?? const []);

  final List<PracticeAttemptRecord> _records;

  @override
  Future<List<PracticeAttemptRecord>> loadRecent({int limit = 10}) async {
    final sorted = List<PracticeAttemptRecord>.of(_records)
      ..sort((a, b) => b.completedAtMs.compareTo(a.completedAtMs));
    return List<PracticeAttemptRecord>.unmodifiable(sorted.take(limit));
  }

  @override
  Future<void> recordAttempt(PracticeAttemptRecord record) async {
    _records.add(record);
  }
}
