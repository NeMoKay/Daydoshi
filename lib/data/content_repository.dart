import 'package:sqlite3/common.dart';

import '../domain/dictionary_entry.dart';
import '../domain/dictionary_ranking.dart';
import '../domain/pinyin.dart';
import '../domain/sign_breakdown.dart';
import '../domain/sign_finder.dart';
import '../domain/story.dart';
import '../domain/strokes.dart';
import '../domain/word.dart';
import '../domain/word_collection.dart';
import '../domain/word_list.dart';

class ContentRepository {
  ContentRepository(this._database);

  static const int resultLimit = 60;
  static const int candidateLimit = 400;

  static final RegExp _chinese = RegExp(r'[\u3400-\u9fff]');
  static final RegExp _cyrillic = RegExp(r'[а-яё]', caseSensitive: false);

  final CommonDatabase _database;

  List<Word> loadWords() {
    final rows = _database.select('SELECT * FROM words ORDER BY id');
    return [for (final row in rows) _wordFrom(row)];
  }

  List<Word> loadExtraWords() {
    final rows = _database.select('SELECT * FROM extra_words');
    return [
      for (final row in rows)
        Word(
          id: Word.ownIdFor(row['hanzi'] as String, row['pinyin'] as String),
          hanzi: row['hanzi'] as String,
          traditional: row['hanzi'] as String,
          pinyin: row['pinyin'] as String,
          level: Word.ownLevel,
          gloss: row['gloss'] as String,
          kinds: row['kinds'] as String,
        ),
    ];
  }

  List<WordList> loadTopicLists(List<Word> words) {
    final wordsById = {for (final word in words) word.id: word};
    final rows = _database.select('''
      SELECT words.id, words.level, topics.code, topics.title
      FROM word_topics
      JOIN words ON words.id = word_topics.word_id
      JOIN topics ON topics.code = word_topics.topic
      ORDER BY words.level, topics.position, words.id
    ''');
    final lists = <String, WordList>{};
    for (final row in rows) {
      final level = row['level'] as int;
      final id = 'hsk$level/${row['code']}';
      final list = lists.putIfAbsent(id, () {
        return WordList(
          id: id,
          title: row['title'] as String,
          level: level,
          words: [],
        );
      });
      list.words.add(wordsById[row['id']]!);
    }
    return lists.values.toList();
  }

  List<WordCollection> loadCollections(List<Word> words) {
    final wordsById = {for (final word in words) word.id: word};
    final rows = _database.select('''
      SELECT
        collections.code, collections.title,
        collection_lists.id AS list_id, collection_lists.title AS list_title,
        collection_words.word_id
      FROM collection_words
      JOIN collection_lists ON collection_lists.id = collection_words.list_id
      JOIN collections ON collections.code = collection_lists.collection
      ORDER BY
        collections.position, collection_lists.position,
        collection_words.position
    ''');
    final collections = <String, WordCollection>{};
    final lists = <String, WordList>{};
    for (final row in rows) {
      final code = row['code'] as String;
      final collection = collections.putIfAbsent(code, () {
        return WordCollection(
          code: code,
          title: row['title'] as String,
          sections: [],
        );
      });
      final listId = row['list_id'] as String;
      final list = lists.putIfAbsent(listId, () {
        final section = WordList(
          id: listId,
          title: row['list_title'] as String,
          level: Word.collectionLevel,
          words: [],
        );
        collection.sections.add(section);
        return section;
      });
      list.words.add(wordsById[row['word_id']]!);
    }
    return collections.values.toList();
  }

  List<Story> loadStories() {
    final stories = <int, Story>{};
    for (final row in _database.select('SELECT * FROM stories ORDER BY id')) {
      final id = row['id'] as int;
      stories[id] = Story(
        id: id,
        listId: row['list_id'] as String,
        title: row['title'] as String,
        titleTranslation: row['title_translation'] as String,
        level: row['level'] as int,
        lines: [],
        variants: [],
      );
    }
    final lines = _database.select(
      'SELECT * FROM story_lines ORDER BY story_id, position',
    );
    for (final row in lines) {
      stories[row['story_id']]!.lines.add(
        _storyLine(row, '${row['story_id']}'),
      );
    }
    final variants = _database.select(
      'SELECT * FROM story_variants ORDER BY story_id, number',
    );
    for (final row in variants) {
      stories[row['story_id']]!.variants.add(
        StoryVariant(
          number: row['number'] as int,
          firstLine: row['first_line'] as int,
          lastLine: row['last_line'] as int,
          title: row['title'] as String,
          titleTranslation: row['title_translation'] as String,
          lines: [],
        ),
      );
    }
    final passages = _database.select(
      'SELECT * FROM story_variant_lines ORDER BY story_id, number, position',
    );
    for (final row in passages) {
      final number = row['number'] as int;
      stories[row['story_id']]!.variants[number - 1].lines.add(
        _storyLine(row, '${row['story_id']}_v$number'),
      );
    }
    return stories.values.toList();
  }

  static StoryLine _storyLine(Row row, String place) {
    return StoryLine(
      code: '${place}_${row['position']}',
      chinese: row['chinese'] as String,
      translation: row['translation'] as String,
    );
  }

  Set<String> loadStrokeCharacters() {
    final rows = _database.select('SELECT hanzi FROM strokes');
    return {for (final row in rows) row['hanzi'] as String};
  }

  CharacterStrokes? loadStrokes(String character) {
    final rows = _database.select('SELECT * FROM strokes WHERE hanzi = ?', [
      character,
    ]);
    if (rows.isEmpty) {
      return null;
    }
    return CharacterStrokes.parse(
      character: character,
      outlines: rows.first['outlines'] as String,
      medians: rows.first['medians'] as String,
    );
  }

  List<SignShape> loadSignShapes() {
    final rows = _database.select('SELECT hanzi, medians FROM strokes');
    return [
      for (final row in rows)
        SignShape.of(
          row['hanzi'] as String,
          CharacterStrokes.parseMedians(row['medians'] as String),
        ),
    ];
  }

  Map<String, String> loadPartNames() {
    final rows = _database.select('SELECT part, name FROM sign_parts');
    return {
      for (final row in rows) row['part'] as String: row['name'] as String,
    };
  }

  Map<String, String> loadSignParts() {
    final rows = _database.select('SELECT sign, parts FROM signs');
    return {
      for (final row in rows) row['sign'] as String: row['parts'] as String,
    };
  }

  SignBreakdown? loadBreakdown(String sign, Map<String, String> names) {
    final rows = _database.select('SELECT * FROM signs WHERE sign = ?', [sign]);
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final meaning = row['meaning'] as String;
    final sound = row['sound'] as String;
    return SignBreakdown(
      sign: sign,
      parts: [
        for (final part in _signsIn(row['parts'] as String))
          SignPart(
            sign: part,
            name: names[part] ?? '',
            role: _roleOf(part, meaning: meaning, sound: sound),
          ),
      ],
      strokeParts: SignBreakdown.parseStrokes(row['strokes'] as String),
      soundReading: row['reading'] as String,
      likeness: SoundLikeness.values[row['likeness'] as int],
      note: row['note'] as String,
    );
  }

  static List<String> _signsIn(String text) {
    return [for (final rune in text.runes) String.fromCharCode(rune)];
  }

  static PartRole _roleOf(
    String part, {
    required String meaning,
    required String sound,
  }) {
    if (part == meaning) {
      return PartRole.meaning;
    }
    if (part == sound) {
      return PartRole.sound;
    }
    return PartRole.none;
  }

  DictionaryEntry? findEntry(String hanzi) {
    final rows = _database.select(
      'SELECT * FROM dictionary WHERE simplified = ?1 OR traditional = ?1 '
      'ORDER BY simplified = ?1 DESC, id LIMIT 1',
      [hanzi],
    );
    if (rows.isEmpty) {
      return null;
    }
    return _entriesFrom(rows).first;
  }

  List<DictionaryEntry> search(String query) {
    final text = query.trim();
    if (_chinese.hasMatch(text)) {
      return _searchChinese(text.replaceAll(RegExp(r'\s'), ''));
    }
    if (_cyrillic.hasMatch(text)) {
      return _searchRussian(text);
    }
    return _searchPinyin(Pinyin.plain(text));
  }

  List<DictionaryEntry> _searchChinese(String text) {
    final rows = _database.select(
      '''
      SELECT * FROM dictionary
      WHERE instr(simplified, ?1) > 0 OR instr(traditional, ?1) > 0
      ORDER BY
        simplified = ?1 OR traditional = ?1 DESC,
        instr(simplified, ?1) = 1 OR instr(traditional, ?1) = 1 DESC,
        level IS NULL,
        level,
        length(simplified),
        id
      LIMIT ?2
      ''',
      [text, resultLimit],
    );
    return _entriesFrom(rows);
  }

  List<DictionaryEntry> _searchPinyin(String reading) {
    if (reading.isEmpty) {
      return const [];
    }
    final rows = _database.select(
      '''
      SELECT dictionary.*, min(dictionary_pinyin.reading) AS matched
      FROM dictionary_pinyin
      JOIN dictionary ON dictionary.id = dictionary_pinyin.dictionary_id
      WHERE dictionary_pinyin.reading >= ?1 AND dictionary_pinyin.reading < ?2
      GROUP BY dictionary.id
      ORDER BY
        matched = ?1 DESC,
        level IS NULL,
        level,
        length(matched),
        dictionary.id
      LIMIT ?3
      ''',
      [reading, '$reading{', resultLimit],
    );
    return _entriesFrom(rows);
  }

  List<DictionaryEntry> _searchRussian(String text) {
    final tokens = RegExp(r'[а-яa-z0-9]+')
        .allMatches(DictionaryRanking.normalize(text))
        .map((match) {
          return '"${match.group(0)}"*';
        });
    final rows = _database.select(
      '''
      SELECT dictionary.*
      FROM dictionary_search
      JOIN dictionary ON dictionary.id = dictionary_search.rowid
      WHERE dictionary_search MATCH ?1
      ORDER BY dictionary.level IS NULL, bm25(dictionary_search)
      LIMIT ?2
      ''',
      [tokens.join(' '), candidateLimit],
    );
    final ranked = DictionaryRanking(text).sort(_entriesFrom(rows));
    return ranked.take(resultLimit).toList();
  }

  List<DictionaryEntry> _entriesFrom(ResultSet rows) {
    return [
      for (final row in rows)
        DictionaryEntry(
          id: row['id'] as int,
          simplified: row['simplified'] as String,
          traditional: row['traditional'] as String,
          pinyin: row['pinyin'] as String,
          senses: (row['gloss'] as String).split('\n'),
          level: row['level'] as int?,
        ),
    ];
  }

  Word _wordFrom(Row row) {
    return Word(
      id: row['id'] as int,
      hanzi: row['hanzi'] as String,
      traditional: row['traditional'] as String,
      pinyin: row['pinyin'] as String,
      level: row['level'] as int,
      gloss: row['gloss'] as String,
      exampleChinese: row['example_zh'] as String,
      examplePinyin: row['example_pinyin'] as String,
      exampleTranslation: row['example_translation'] as String,
      kinds: row['kinds'] as String,
    );
  }

  void close() {
    _database.close();
  }
}
