import 'package:flutter/foundation.dart';

import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../domain/calendar_day.dart';
import '../domain/dictionary_entry.dart';
import '../domain/learning_plan.dart';
import '../domain/progress_backup.dart';
import '../domain/progress_book.dart';
import '../domain/stroke_matcher.dart';
import '../domain/strokes.dart';
import '../domain/study_event.dart';
import '../domain/study_session.dart';
import '../domain/study_settings.dart';
import '../domain/tone_exercise.dart';
import '../domain/word.dart';
import '../domain/word_example.dart';
import '../domain/word_import.dart';
import '../domain/word_list.dart';
import '../domain/word_segmenter.dart';
import '../domain/writing_exercise.dart';
import 'text_studio.dart';

class LevelProgress {
  const LevelProgress({
    required this.level,
    required this.mastered,
    required this.total,
  });

  final int level;
  final int mastered;
  final int total;

  double get share {
    if (total == 0) {
      return 0;
    }
    return mastered / total;
  }
}

class ImportResult {
  const ImportResult({required this.words, required this.unknown});

  final List<Word> words;
  final List<String> unknown;
}

class StudyController extends ChangeNotifier {
  StudyController({
    required this._content,
    required this._progress,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final words = _content.loadWords();
    _words = LearningPlanner.inLearningOrder(words);
    _wordsById = {for (final word in words) word.id: word};
    _strokeCharacters = _content.loadStrokeCharacters();
    _segmenter = WordSegmenter(words.map((word) => word.hanzi));
    _topicLists = _content.loadTopicLists(words);
    _levelLists = [
      for (final level in levels)
        WordList(
          id: 'hsk$level',
          title: 'Все слова HSK $level',
          level: level,
          words: words.where((word) {
            return word.level == level;
          }).toList(),
        ),
    ];
    _reload();
  }

  static const List<int> levels = [1, 2, 3, 4];
  static const int examplesPerWord = 4;

  final ContentRepository _content;
  final ProgressRepository _progress;
  final DateTime Function() _clock;

  late final List<Word> _words;
  late final Map<int, Word> _wordsById;
  late final Set<String> _strokeCharacters;
  late final WordSegmenter _segmenter;
  late final TextStudio texts = TextStudio(
    content: _content,
    words: _wordsById.values.toList(),
    examplesFor: examplesFor,
    examples: _words.map(_exampleOf),
  );
  late final List<WordList> _topicLists;
  late final List<WordList> _levelLists;
  late ProgressBook _book;
  late StudySettings _settings;
  late Set<String> _favourites;
  late List<WordList> _ownLists;
  final Map<int, bool> _tonedWords = {};

  void _reload() {
    _settings = _progress.loadSettings();
    _favourites = _progress.loadFavouriteLists();
    _book = ProgressBook.replay(_progress.loadEvents());
    _reloadOwnLists();
  }

  void _reloadOwnLists() {
    final ownWords = {
      for (final word in _progress.loadOwnWords()) word.id: word,
    };
    _ownLists = [
      for (final list in _progress.loadOwnLists())
        WordList(
          id: list.id,
          title: list.title,
          level: Word.ownLevel,
          words: [
            for (final id in list.wordIds) ?(_wordsById[id] ?? ownWords[id]),
          ],
        ),
    ];
  }

  ReadingText openStory(WordList list) {
    final last = _progress.lastStoryOf(list.id);
    final saved = last == null ? null : texts.restoreText(list, last);
    return _remember(list, saved ?? texts.textsFor(list).first);
  }

  ReadingText writeStory(WordList list, {required ReadingText after}) {
    return _remember(
      list,
      texts.writeStory(
        list,
        read: _progress.loadReadStories(),
        current: after.code,
      ),
    );
  }

  ReadingText _remember(WordList list, ReadingText text) {
    _progress.saveReadStory(list.id, text.code, _clock());
    return text;
  }

  StudySettings get settings {
    return _settings;
  }

  CalendarDay get today {
    return CalendarDay.of(_clock());
  }

  StudyMode get mainMode {
    return _settings.lessonModes.first;
  }

  LearningPlanner get _planner {
    return LearningPlanner(
      book: _book,
      settings: _settings,
      supports: supports,
    );
  }

  bool supports(Word word, StudyMode mode) {
    switch (mode) {
      case StudyMode.meaning:
        return true;
      case StudyMode.tones:
        return _hasTones(word);
      case StudyMode.writing:
        final characters = word.characters;
        return characters.isNotEmpty &&
            characters.every(_strokeCharacters.contains);
      case StudyMode.pronunciation:
        return word.pinyin.isNotEmpty;
    }
  }

  bool _hasTones(Word word) {
    return _tonedWords.putIfAbsent(word.id, () {
      return ToneExercise.isPossible(word);
    });
  }

  ToneExercise tonesFor(Word word) {
    return ToneExercise.of(word);
  }

  int get learnedToday {
    return _book.activityOn(today).learnedIn(mainMode);
  }

  int get remainingToday {
    return (_settings.dailyGoal - learnedToday).clamp(0, _settings.dailyGoal);
  }

  int get streak {
    return _book.streakOn(today);
  }

  int get totalAnswers {
    return _book.totalAnswers;
  }

  int get totalPassed {
    return _book.totalPassed;
  }

  int get masteredTotal {
    return _words.where(_planner.isMastered).length;
  }

  int learnedHere([StudyMode mode = StudyMode.meaning]) {
    return _words.where((word) {
      return _book.statusOf(word.id, mode) == WordStatus.learned;
    }).length;
  }

  DayActivity activityOn(CalendarDay day) {
    return _book.activityOn(day);
  }

  WordStatus statusOf(Word word, [StudyMode mode = StudyMode.meaning]) {
    return _planner.statusOf(word, mode);
  }

  bool isMastered(Word word) {
    return _planner.isMastered(word);
  }

  double shareOf(Word word) {
    final modes = _settings.lessonModes.where((mode) {
      return supports(word, mode);
    });
    if (modes.isEmpty) {
      return 0;
    }
    final mastered = modes.where((mode) {
      return _planner.isMastered(word, mode);
    });
    return mastered.length / modes.length;
  }

  int masteredIn(WordList list) {
    return list.words.where(_planner.isMastered).length;
  }

  LevelProgress levelProgress(int level) {
    final list = levelList(level);
    return LevelProgress(
      level: level,
      mastered: masteredIn(list),
      total: list.words.length,
    );
  }

  WordList levelList(int level) {
    return _levelLists.firstWhere((list) {
      return list.level == level;
    });
  }

  List<WordList> topicLists(int level) {
    return _topicLists.where((list) {
      return list.level == level;
    }).toList();
  }

  List<WordList> get ownLists {
    return _ownLists;
  }

  Map<String, WordList> get _listsById {
    return {
      for (final list in [..._levelLists, ..._topicLists, ..._ownLists])
        list.id: list,
    };
  }

  WordList? findList(String id) {
    return _listsById[id];
  }

  List<WordList> get favouriteLists {
    final byId = _listsById;
    return [for (final id in _favourites) ?byId[id]];
  }

  bool isFavourite(WordList list) {
    return _favourites.contains(list.id);
  }

  void toggleFavourite(WordList list) {
    if (_favourites.remove(list.id)) {
      _progress.removeFavouriteList(list.id);
    } else {
      _addFavourite(list.id);
    }
    notifyListeners();
  }

  void _addFavourite(String listId) {
    _favourites.add(listId);
    _progress.addFavouriteList(listId, _clock());
  }

  WordList createList(String title) {
    final list = _progress.createOwnList(title, _clock());
    _addFavourite(list.id);
    _reloadOwnLists();
    notifyListeners();
    return findList(list.id)!;
  }

  void renameList(WordList list, String title) {
    _progress.renameOwnList(list.id, title);
    _reloadOwnLists();
    notifyListeners();
  }

  void deleteList(WordList list) {
    _progress.deleteOwnList(list.id);
    _favourites.remove(list.id);
    _reloadOwnLists();
    notifyListeners();
  }

  void addToList(WordList list, List<Word> words) {
    _progress.addToOwnList(list.id, words);
    _reloadOwnLists();
    notifyListeners();
  }

  void removeFromList(WordList list, Word word) {
    _progress.removeFromOwnList(list.id, word.id);
    _reloadOwnLists();
    notifyListeners();
  }

  Word wordFromEntry(DictionaryEntry entry) {
    final known = studyWordsFor(entry.simplified);
    if (known.isNotEmpty) {
      return known.first;
    }
    return Word(
      id: Word.ownIdFor(entry.simplified, entry.pinyin),
      hanzi: entry.simplified,
      traditional: entry.traditional,
      pinyin: entry.pinyin,
      level: Word.ownLevel,
      gloss: entry.summary,
    );
  }

  ImportResult readWords(String text) {
    final words = <Word>[];
    final unknown = <String>[];
    for (final line in WordImport.parse(text)) {
      final word = _wordFromLine(line);
      if (word == null) {
        unknown.add(line.hanzi);
      } else {
        words.add(word);
      }
    }
    return ImportResult(words: words, unknown: unknown);
  }

  Word? _wordFromLine(ImportedLine line) {
    final known = studyWordsFor(line.hanzi);
    if (known.isNotEmpty) {
      return known.first;
    }
    final entry = _content.findEntry(line.hanzi);
    if (line.gloss.isEmpty) {
      return entry == null ? null : wordFromEntry(entry);
    }
    final pinyin = line.pinyin.isEmpty ? entry?.pinyin ?? '' : line.pinyin;
    return Word(
      id: Word.ownIdFor(line.hanzi, pinyin),
      hanzi: line.hanzi,
      traditional: entry?.traditional ?? line.hanzi,
      pinyin: pinyin,
      level: Word.ownLevel,
      gloss: line.gloss,
    );
  }

  List<Word> _wordsByPriority() {
    final ordered = <int, Word>{};
    for (final list in favouriteLists) {
      for (final word in _inOrder(list)) {
        ordered.putIfAbsent(word.id, () {
          return word;
        });
      }
    }
    for (final word in _words.where(_belongsToCurrentCourse)) {
      ordered.putIfAbsent(word.id, () {
        return word;
      });
    }
    return ordered.values.toList();
  }

  List<Word> _inOrder(WordList list) {
    if (list.isOwn) {
      return list.words;
    }
    return LearningPlanner.inLearningOrder(list.words);
  }

  bool _belongsToCurrentCourse(Word word) {
    if (word.level <= _settings.targetLevel) {
      return true;
    }
    return StudyMode.values.any((mode) {
      return _planner.statusOf(word, mode) != WordStatus.fresh;
    });
  }

  bool get isTargetLevelComplete {
    final progress = levelProgress(_settings.targetLevel);
    return progress.mastered == progress.total;
  }

  LearningPlan todayPlan() {
    return _planner.build(
      words: _wordsByPriority(),
      modes: _settings.lessonModes,
      now: _clock(),
      newLimit: remainingToday,
    );
  }

  LearningPlan extraPlan() {
    return _planner.build(
      words: _wordsByPriority(),
      modes: _settings.lessonModes,
      now: _clock(),
      newLimit: _settings.dailyGoal,
    );
  }

  LearningPlan listPlan(WordList list, {List<StudyMode>? modes}) {
    final limit = remainingToday == 0 ? _settings.dailyGoal : remainingToday;
    return _planner.build(
      words: _inOrder(list),
      modes: modes ?? _settings.lessonModes,
      now: _clock(),
      newLimit: limit,
    );
  }

  LearningPlan practicePlan(WordList list, {List<StudyMode>? modes}) {
    return _planner.practice(
      words: list.words,
      modes: modes ?? _settings.lessonModes,
    );
  }

  void answer(StudySession session, {required bool passed}) {
    final task = session.current;
    if (task == null) {
      return;
    }
    _record(
      word: task.word,
      kind: StudyEventKind.answer,
      mode: task.mode,
      passed: passed,
    );
    session.resolveCurrent(
      passed: passed,
      settled: _book.isSettled(task.word.id, task.mode),
    );
    notifyListeners();
  }

  void markCurrentKnown(StudySession session) {
    final task = session.current;
    if (task == null) {
      return;
    }
    _recordKnown(task.word, known: true);
    session.skipCurrentWord();
    notifyListeners();
  }

  void setKnown(Word word, {required bool known}) {
    _recordKnown(word, known: known);
    notifyListeners();
  }

  void _recordKnown(Word word, {required bool known}) {
    for (final mode in StudyMode.values) {
      _record(
        word: word,
        kind: known ? StudyEventKind.markKnown : StudyEventKind.unmarkKnown,
        mode: mode,
        passed: known,
      );
    }
  }

  void _record({
    required Word word,
    required StudyEventKind kind,
    required StudyMode mode,
    required bool passed,
  }) {
    final event = _progress.record(
      wordId: word.id,
      kind: kind,
      mode: mode,
      passed: passed,
      moment: _clock(),
    );
    _book.apply(event);
  }

  void resetList(WordList list) {
    _progress.deleteEventsOf(list.words.map((word) => word.id));
    _book = ProgressBook.replay(_progress.loadEvents());
    notifyListeners();
  }

  void resetProgress() {
    _progress.deleteAllEvents();
    _book = ProgressBook.replay(const []);
    notifyListeners();
  }

  void changeSettings(StudySettings Function(StudySettings current) change) {
    _settings = change(_settings);
    _progress.saveSettings(_settings);
    notifyListeners();
  }

  String exportProgress() {
    return _progress.createBackup().encode();
  }

  int importProgress(String text) {
    final backup = ProgressBackup.decode(text);
    final before = _book.totalAnswers;
    _progress.mergeBackup(backup, _clock());
    _reload();
    notifyListeners();
    return _book.totalAnswers - before;
  }

  WritingExercise writingFor(Word word) {
    final isNew = statusOf(word, StudyMode.writing) == WordStatus.fresh;
    return WritingExercise(
      characters: strokesOf(word),
      startsWithOutline: isNew || _settings.writingLevel == WritingLevel.easy,
      matcher: StrokeMatcher(
        leniency: _settings.strokeRule == StrokeRule.lenient ? 1.5 : 1,
      ),
    );
  }

  List<CharacterStrokes> strokesOf(Word word) {
    return [
      for (final character in word.characters) ?_content.loadStrokes(character),
    ];
  }

  CharacterStrokes? strokesFor(String character) {
    return _content.loadStrokes(character);
  }

  Iterable<Word> get courseWords {
    return _words.where((word) {
      return !word.isOwn;
    });
  }

  Word? courseWord(String hanzi) {
    for (final word in courseWords) {
      if (word.hanzi == hanzi) {
        return word;
      }
    }
    return null;
  }

  List<WordExample> examplesFor(Word word) {
    final examples = <WordExample>[];
    if (word.hasExample) {
      examples.add(_exampleOf(word));
    }
    for (final other in _words) {
      if (examples.length >= examplesPerWord) {
        break;
      }
      if (other.id == word.id || !other.exampleChinese.contains(word.hanzi)) {
        continue;
      }
      final example = _exampleOf(other);
      if (example.parts.contains(word.hanzi) || word.isOwn) {
        examples.add(example);
      }
    }
    return examples;
  }

  WordExample _exampleOf(Word word) {
    return WordExample(
      wordId: word.id,
      chinese: word.exampleChinese,
      pinyin: word.examplePinyin,
      translation: word.exampleTranslation,
      parts: _segmenter.split(word.exampleChinese),
    );
  }

  List<DictionaryEntry> search(String query) {
    return _content.search(query);
  }

  List<Word> studyWordsFor(String hanzi) {
    return _words.where((word) {
      return word.hanzi == hanzi;
    }).toList();
  }
}
