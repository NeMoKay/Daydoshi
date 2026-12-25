import 'dart:math';

import 'package:sqlite3/common.dart';

import '../domain/practice/practice_log.dart';
import '../domain/progress_backup.dart';
import '../domain/study_event.dart';
import '../domain/study_settings.dart';
import '../domain/word.dart';

class ProgressRepository {
  ProgressRepository(this._database) {
    _upgrade();
  }

  static const List<String> _upgrades = [
    '''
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
    ''',
    '''
      CREATE TABLE own_words(
        id INTEGER PRIMARY KEY,
        hanzi TEXT NOT NULL,
        traditional TEXT NOT NULL,
        pinyin TEXT NOT NULL,
        gloss TEXT NOT NULL
      );
      CREATE TABLE own_lists(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE own_list_words(
        list_id TEXT NOT NULL REFERENCES own_lists(id),
        word_id INTEGER NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY(list_id, word_id)
      ) WITHOUT ROWID;
    ''',
    '''
      CREATE TABLE read_stories(
        list_id TEXT NOT NULL,
        code TEXT NOT NULL,
        read_at INTEGER NOT NULL,
        PRIMARY KEY(list_id, code)
      ) WITHOUT ROWID;
    ''',
    '''
      CREATE TABLE practice(
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        topic TEXT NOT NULL,
        passed INTEGER NOT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE seals(
        code TEXT PRIMARY KEY,
        earned_at INTEGER NOT NULL
      );
    ''',
    '''
      ALTER TABLE read_stories ADD COLUMN place INTEGER NOT NULL DEFAULT 0;
    ''',
  ];

  static int get schemaVersion {
    return _upgrades.length;
  }

  final CommonDatabase _database;
  final Random _random = Random.secure();

  void _upgrade() {
    final current = _database.userVersion;
    for (var version = current; version < schemaVersion; version += 1) {
      _together(() {
        _database.execute(_upgrades[version]);
        _database.userVersion = version + 1;
      });
    }
  }

  void _together(void Function() change) {
    _database.execute('BEGIN');
    try {
      change();
      _database.execute('COMMIT');
    } catch (_) {
      _database.execute('ROLLBACK');
      rethrow;
    }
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
    _insertEvent(event);
    return event;
  }

  void _insertEvent(StudyEvent event) {
    _database.execute('INSERT OR IGNORE INTO events VALUES(?, ?, ?, ?, ?, ?)', [
      event.id,
      event.wordId,
      event.kind.name,
      event.mode.name,
      event.passed ? 1 : 0,
      event.createdAt.millisecondsSinceEpoch,
    ]);
  }

  void deleteAllEvents() {
    _together(() {
      _database.execute('DELETE FROM events');
      _database.execute('DELETE FROM practice');
      _database.execute('DELETE FROM seals');
    });
  }

  void deleteEventsOf(Iterable<int> wordIds) {
    _together(() {
      final statement = _database.prepare(
        'DELETE FROM events WHERE word_id = ?',
      );
      for (final wordId in wordIds) {
        statement.execute([wordId]);
      }
      statement.close();
    });
  }

  List<PracticeAnswer> loadPractice() {
    final rows = _database.select(
      'SELECT * FROM practice ORDER BY created_at, id',
    );
    final answers = <PracticeAnswer>[];
    for (final row in rows) {
      final kind = PracticeKind.values.asNameMap()[row['kind']];
      if (kind == null) {
        continue;
      }
      answers.add(
        PracticeAnswer(
          id: row['id'] as String,
          kind: kind,
          topic: row['topic'] as String,
          passed: row['passed'] == 1,
          createdAt: _momentOf(row['created_at'] as int),
        ),
      );
    }
    return answers;
  }

  PracticeAnswer recordPractice({
    required PracticeKind kind,
    required String topic,
    required bool passed,
    required DateTime moment,
  }) {
    final answer = PracticeAnswer(
      id: _newIdentifier(),
      kind: kind,
      topic: topic,
      passed: passed,
      createdAt: _momentOf(moment.millisecondsSinceEpoch),
    );
    _insertPractice(answer);
    return answer;
  }

  void _insertPractice(PracticeAnswer answer) {
    _database.execute('INSERT OR IGNORE INTO practice VALUES(?, ?, ?, ?, ?)', [
      answer.id,
      answer.kind.name,
      answer.topic,
      answer.passed ? 1 : 0,
      answer.createdAt.millisecondsSinceEpoch,
    ]);
  }

  Map<String, DateTime> loadSeals() {
    final rows = _database.select('SELECT * FROM seals ORDER BY earned_at');
    return {
      for (final row in rows)
        row['code'] as String: _momentOf(row['earned_at'] as int),
    };
  }

  void saveSeal(String code, DateTime moment) {
    _database.execute('INSERT OR IGNORE INTO seals VALUES(?, ?)', [
      code,
      moment.millisecondsSinceEpoch,
    ]);
  }

  static DateTime _momentOf(int milliseconds) {
    return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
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

  Set<String> loadReadStories() {
    final rows = _database.select('SELECT DISTINCT code FROM read_stories');
    return {for (final row in rows) row['code'] as String};
  }

  String? lastStoryOf(String listId) {
    final rows = _database.select(
      'SELECT code FROM read_stories WHERE list_id = ? '
      'ORDER BY read_at DESC LIMIT 1',
      [listId],
    );
    return rows.isEmpty ? null : rows.first['code'] as String;
  }

  void saveReadStory(String listId, String code, DateTime moment) {
    _database.execute(
      'INSERT INTO read_stories(list_id, code, read_at) VALUES(?, ?, ?) '
      'ON CONFLICT(list_id, code) DO UPDATE SET read_at = excluded.read_at',
      [listId, code, moment.millisecondsSinceEpoch],
    );
  }

  int loadStoryPlace(String listId, String code) {
    final rows = _database.select(
      'SELECT place FROM read_stories WHERE list_id = ? AND code = ?',
      [listId, code],
    );
    return rows.isEmpty ? 0 : rows.first['place'] as int;
  }

  void saveStoryPlace(String listId, String code, int place) {
    _database.execute(
      'UPDATE read_stories SET place = ? WHERE list_id = ? AND code = ?',
      [place, listId, code],
    );
  }

  List<Word> loadOwnWords() {
    final rows = _database.select('SELECT * FROM own_words ORDER BY id');
    return [
      for (final row in rows)
        Word(
          id: row['id'] as int,
          hanzi: row['hanzi'] as String,
          traditional: row['traditional'] as String,
          pinyin: row['pinyin'] as String,
          gloss: row['gloss'] as String,
          level: Word.ownLevel,
        ),
    ];
  }

  List<OwnList> loadOwnLists() {
    final rows = _database.select(
      'SELECT * FROM own_lists ORDER BY created_at, id',
    );
    return [
      for (final row in rows)
        OwnList(
          id: row['id'] as String,
          title: row['title'] as String,
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row['created_at'] as int,
            isUtc: true,
          ),
          wordIds: _wordIdsOf(row['id'] as String),
        ),
    ];
  }

  List<int> _wordIdsOf(String listId) {
    final rows = _database.select(
      'SELECT word_id FROM own_list_words WHERE list_id = ? '
      'ORDER BY position, word_id',
      [listId],
    );
    return [for (final row in rows) row['word_id'] as int];
  }

  OwnList createOwnList(String title, DateTime moment) {
    final list = OwnList(
      id: 'own/${_newIdentifier()}',
      title: title,
      createdAt: moment,
      wordIds: const [],
    );
    _insertList(list);
    return list;
  }

  void _insertList(OwnList list) {
    _database.execute('INSERT OR IGNORE INTO own_lists VALUES(?, ?, ?)', [
      list.id,
      list.title,
      list.createdAt.millisecondsSinceEpoch,
    ]);
  }

  void renameOwnList(String listId, String title) {
    _database.execute('UPDATE own_lists SET title = ? WHERE id = ?', [
      title,
      listId,
    ]);
  }

  void deleteOwnList(String listId) {
    _together(() {
      _database.execute('DELETE FROM own_list_words WHERE list_id = ?', [
        listId,
      ]);
      _database.execute('DELETE FROM own_lists WHERE id = ?', [listId]);
      removeFavouriteList(listId);
    });
  }

  void addToOwnList(String listId, List<Word> words) {
    _together(() {
      words.where((word) => word.isOwn).forEach(_insertWord);
      _insertListWords(listId, [for (final word in words) word.id]);
    });
  }

  void _insertWord(Word word) {
    _database.execute('INSERT OR IGNORE INTO own_words VALUES(?, ?, ?, ?, ?)', [
      word.id,
      word.hanzi,
      word.traditional,
      word.pinyin,
      word.gloss,
    ]);
  }

  void _insertListWords(String listId, List<int> wordIds) {
    final rows = _database.select(
      'SELECT coalesce(max(position), 0) AS last FROM own_list_words '
      'WHERE list_id = ?',
      [listId],
    );
    var position = rows.first['last'] as int;
    for (final wordId in wordIds) {
      position += 1;
      _database.execute(
        'INSERT OR IGNORE INTO own_list_words VALUES(?, ?, ?)',
        [listId, wordId, position],
      );
    }
  }

  void removeFromOwnList(String listId, int wordId) {
    _database.execute(
      'DELETE FROM own_list_words WHERE list_id = ? AND word_id = ?',
      [listId, wordId],
    );
  }

  ProgressBackup createBackup() {
    return ProgressBackup(
      events: loadEvents(),
      settings: loadSettings(),
      favourites: loadFavouriteLists().toList(),
      ownWords: loadOwnWords(),
      ownLists: loadOwnLists(),
      practice: loadPractice(),
      seals: loadSeals(),
    );
  }

  void mergeBackup(ProgressBackup backup, DateTime moment) {
    final startsEmpty = loadEvents().isEmpty;
    _together(() {
      backup.events.forEach(_insertEvent);
      backup.ownWords.forEach(_insertWord);
      for (final list in backup.ownLists) {
        _insertList(list);
        _insertListWords(list.id, list.wordIds);
      }
      for (final listId in backup.favourites) {
        addFavouriteList(listId, moment);
      }
      backup.practice.forEach(_insertPractice);
      backup.seals.forEach(saveSeal);
      if (startsEmpty) {
        saveSettings(backup.settings);
      }
    });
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
