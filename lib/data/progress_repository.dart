import 'dart:math';

import 'package:sqlite3/common.dart';

import '../domain/study_event.dart';
import '../domain/study_settings.dart';

class ProgressRepository {
  ProgressRepository(this._database) {
    _createTables();
  }

  static const int schemaVersion = 1;

  final CommonDatabase _database;
  final Random _random = Random.secure();

  void _createTables() {
    if (_database.userVersion >= schemaVersion) {
      return;
    }
    _database.execute('''
      BEGIN;
      CREATE TABLE events(
        id TEXT PRIMARY KEY,
        word_id INTEGER NOT NULL,
        kind TEXT NOT NULL,
        mode TEXT NOT NULL,
        passed INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE settings(
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
      CREATE TABLE favourite_lists(
        list_id TEXT PRIMARY KEY,
        added_at INTEGER NOT NULL
      );
      PRAGMA user_version = $schemaVersion;
      COMMIT;
    ''');
  }

  List<StudyEvent> loadEvents() {
    final rows = _database.select(
      'SELECT * FROM events ORDER BY created_at, id',
    );
    final events = <StudyEvent>[];
    for (final row in rows) {
      final kind = StudyEventKind.values.asNameMap()[row['kind']];
      final mode = StudyMode.values.asNameMap()[row['mode']];
      if (kind == null || mode == null) {
        continue;
      }
      events.add(
        StudyEvent(
          id: row['id'] as String,
          wordId: row['word_id'] as int,
          kind: kind,
          mode: mode,
          passed: row['passed'] == 1,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at'] as int,
            isUtc: true,
          ),
        ),
      );
    }
    return events;
  }

  StudyEvent record({
    required int wordId,
    required StudyEventKind kind,
    required StudyMode mode,
    required bool passed,
    required DateTime moment,
  }) {
    final event = StudyEvent(
      id: _newIdentifier(),
      wordId: wordId,
      kind: kind,
      mode: mode,
      passed: passed,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        moment.millisecondsSinceEpoch,
        isUtc: true,
      ),
    );
    _database.execute('INSERT INTO events VALUES(?, ?, ?, ?, ?, ?)', [
      event.id,
      event.wordId,
      event.kind.name,
      event.mode.name,
      event.passed ? 1 : 0,
      event.createdAt.millisecondsSinceEpoch,
    ]);
    return event;
  }

  StudySettings loadSettings() {
    final rows = _database.select('SELECT key, value FROM settings');
    return StudySettings.fromMap({
      for (final row in rows) row['key'] as String: row['value'] as String,
    });
  }

  void saveSettings(StudySettings settings) {
    final statement = _database.prepare(
      'INSERT OR REPLACE INTO settings VALUES(?, ?)',
    );
    for (final entry in settings.toMap().entries) {
      statement.execute([entry.key, entry.value]);
    }
    statement.close();
  }

  Set<String> loadFavouriteLists() {
    final rows = _database.select(
      'SELECT list_id FROM favourite_lists ORDER BY added_at, list_id',
    );
    return {for (final row in rows) row['list_id'] as String};
  }

  void addFavouriteList(String listId, DateTime moment) {
    _database.execute('INSERT OR IGNORE INTO favourite_lists VALUES(?, ?)', [
      listId,
      moment.millisecondsSinceEpoch,
    ]);
  }

  void removeFavouriteList(String listId) {
    _database.execute('DELETE FROM favourite_lists WHERE list_id = ?', [
      listId,
    ]);
  }

  String _newIdentifier() {
    final buffer = StringBuffer();
    for (var index = 0; index < 16; index += 1) {
      final byte = _random.nextInt(256);
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  void close() {
    _database.close();
  }
}
