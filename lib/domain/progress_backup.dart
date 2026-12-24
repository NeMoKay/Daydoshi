import 'dart:convert';

import 'practice/practice_log.dart';
import 'study_event.dart';
import 'study_settings.dart';
import 'word.dart';

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() {
    return message;
  }
}

class OwnList {
  const OwnList({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.wordIds,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  final List<int> wordIds;
}

class ProgressBackup {
  const ProgressBackup({
    required this.events,
    required this.settings,
    required this.favourites,
    required this.ownWords,
    required this.ownLists,
    this.practice = const [],
    this.seals = const {},
  });

  static const String format = 'daydoshi-progress';
  static const int version = 1;
  static const String extension = 'json';

  final List<StudyEvent> events;
  final StudySettings settings;
  final List<String> favourites;
  final List<Word> ownWords;
  final List<OwnList> ownLists;
  final List<PracticeAnswer> practice;
  final Map<String, DateTime> seals;

  String encode() {
    return jsonEncode({
      'format': format,
      'version': version,
      'settings': settings.toMap(),
      'favourites': favourites,
      'words': [for (final word in ownWords) _wordToMap(word)],
      'lists': [for (final list in ownLists) _listToMap(list)],
      'events': [for (final event in events) _eventToMap(event)],
      'practice': [for (final answer in practice) _practiceToMap(answer)],
      'seals': {
        for (final entry in seals.entries)
          entry.key: entry.value.millisecondsSinceEpoch,
      },
    });
  }

  factory ProgressBackup.decode(String text) {
    final Object? data;
    try {
      data = jsonDecode(text);
    } on FormatException {
      throw const BackupException('Это не файл прогресса Shilao.');
    }
    if (data is! Map<String, dynamic> || data['format'] != format) {
      throw const BackupException('Это не файл прогресса Shilao.');
    }
    if (data['version'] != version) {
      throw const BackupException(
        'Файл сохранён более новой версией Shilao. Обновите программу.',
      );
    }
    try {
      return ProgressBackup(
        events: [
          for (final item in data['events'] as List) ?_eventFromMap(item),
        ],
        settings: StudySettings.fromMap(
          (data['settings'] as Map).cast<String, String>(),
        ),
        favourites: (data['favourites'] as List).cast<String>().toList(),
        ownWords: [
          for (final item in data['words'] as List) _wordFromMap(item),
        ],
        ownLists: [
          for (final item in data['lists'] as List) _listFromMap(item),
        ],
        practice: [
          for (final item in (data['practice'] ?? const []) as List)
            ?_practiceFromMap(item),
        ],
        seals: {
          for (final entry in ((data['seals'] ?? const {}) as Map).entries)
            entry.key as String: _momentOf(entry.value as int),
        },
      );
    } on TypeError {
      throw const BackupException('Файл прогресса повреждён.');
    }
  }

  static Map<String, Object> _eventToMap(StudyEvent event) {
    return {
      'id': event.id,
      'word': event.wordId,
      'kind': event.kind.name,
      'mode': event.mode.name,
      'passed': event.passed,
      'time': event.createdAt.millisecondsSinceEpoch,
    };
  }

  static StudyEvent? _eventFromMap(dynamic item) {
    final kind = StudyEventKind.values.asNameMap()[item['kind']];
    final mode = StudyMode.values.asNameMap()[item['mode']];
    if (kind == null || mode == null) {
      return null;
    }
    return StudyEvent(
      id: item['id'] as String,
      wordId: item['word'] as int,
      kind: kind,
      mode: mode,
      passed: item['passed'] as bool,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        item['time'] as int,
        isUtc: true,
      ),
    );
  }

  static Map<String, Object> _practiceToMap(PracticeAnswer answer) {
    return {
      'id': answer.id,
      'kind': answer.kind.name,
      'topic': answer.topic,
      'passed': answer.passed,
      'time': answer.createdAt.millisecondsSinceEpoch,
    };
  }

  static PracticeAnswer? _practiceFromMap(dynamic item) {
    final kind = PracticeKind.values.asNameMap()[item['kind']];
    if (kind == null) {
      return null;
    }
    return PracticeAnswer(
      id: item['id'] as String,
      kind: kind,
      topic: item['topic'] as String,
      passed: item['passed'] as bool,
      createdAt: _momentOf(item['time'] as int),
    );
  }

  static DateTime _momentOf(int milliseconds) {
    return DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
  }

  static Map<String, Object> _wordToMap(Word word) {
    return {
      'id': word.id,
      'hanzi': word.hanzi,
      'traditional': word.traditional,
      'pinyin': word.pinyin,
      'gloss': word.gloss,
    };
  }

  static Word _wordFromMap(dynamic item) {
    return Word(
      id: item['id'] as int,
      hanzi: item['hanzi'] as String,
      traditional: item['traditional'] as String,
      pinyin: item['pinyin'] as String,
      gloss: item['gloss'] as String,
      level: Word.ownLevel,
    );
  }

  static Map<String, Object> _listToMap(OwnList list) {
    return {
      'id': list.id,
      'title': list.title,
      'created': list.createdAt.millisecondsSinceEpoch,
      'words': list.wordIds,
    };
  }

  static OwnList _listFromMap(dynamic item) {
    return OwnList(
      id: item['id'] as String,
      title: item['title'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        item['created'] as int,
        isUtc: true,
      ),
      wordIds: (item['words'] as List).cast<int>().toList(),
    );
  }
}
