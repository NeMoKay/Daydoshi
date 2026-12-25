import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../domain/achievements.dart';
import '../domain/analysis/text_analyzer.dart';
import '../domain/calendar_day.dart';
import '../domain/dictionary_entry.dart';
import '../domain/learning_plan.dart';
import '../domain/practice/practice_log.dart';
import '../domain/progress_backup.dart';
import '../domain/progress_book.dart';
import '../domain/stroke_matcher.dart';
import '../domain/strokes.dart';
import '../domain/study_event.dart';
import '../domain/study_session.dart';
import '../domain/study_settings.dart';
import '../domain/tone_exercise.dart';
import '../domain/typed_pinyin.dart';
import '../domain/word.dart';
import '../domain/word_collection.dart';
import '../domain/word_example.dart';
import '../domain/word_import.dart';
import '../domain/word_list.dart';
import '../domain/writing_exercise.dart';
import 'practice_studio.dart';
import 'sign_studio.dart';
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
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random() {
    final words = _content.loadWords();
    _words = LearningPlanner.inLearningOrder(words);
    _wordsById = {for (final word in words) word.id: word};
    _strokeCharacters = _content.loadStrokeCharacters();
    _analyzer = TextAnalyzer(
      words: [..._words, ..._content.loadExtraWords()],
      findEntry: _content.findEntry,
    );
    _topicLists = _content.loadTopicLists(words);
    collections = _content.loadCollections(words);
    _collectionLists = [
      for (final collection in collections) ...collection.lists,
    ];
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

  static const List<int> levels = [1, 2, 3, 4, 5];
  static const int examplesPerWord = 4;
  static const int _shortPhrase = 6;

  final ContentRepository _content;
  final ProgressRepository _progress;
  final DateTime Function() _clock;
  final Random _random;

  late final List<Word> _words;
  late final Map<String, List<Word>> _wordsByHanzi = _groupedByHanzi(_words);
  late final Map<int, Word> _wordsById;
  late final Set<String> _strokeCharacters;
  late final TextAnalyzer _analyzer;
  late final TextStudio texts = TextStudio(
    content: _content,
    analyzer: _analyzer,
    examplesFor: examplesFor,
    examples: _words.map(_exampleOf),
  );
  late final PracticeStudio practice = PracticeStudio(
    words: courseWords,
    analyzer: _analyzer,
    exampleOf: _exampleOf,
    log: () {
      return _practice;
    },
    isStarted: (word) {
      return _planner.statusOf(word) != WordStatus.fresh;
    },
    random: _random,
  );
  late final SignStudio signs = SignStudio(content: _content, words: _words);
  late final List<WordCollection> collections;
  late final List<WordList> _topicLists;
  late final List<WordList> _collectionLists;
  late final List<WordList> _levelLists;
  late ProgressBook _book;
  late StudySettings _settings;
  late Set<String> _favourites;
  late List<WordList> _ownLists;
  late Map<int, Word> _ownWords;
  late PracticeLog _practice;
  late Map<String, DateTime> _seals;
  final Map<int, bool> _tonedWords = {};

  void _reload() {
    _settings = _progress.loadSettings();
    _favourites = _progress.loadFavouriteLists();
    _book = ProgressBook.replay(_progress.loadEvents());
    _practice = PracticeLog(_progress.loadPractice());
    _seals = _progress.loadSeals();
    _reloadOwnLists();
  }

  void _reloadOwnLists() {
    _ownWords = {for (final word in _progress.loadOwnWords()) word.id: word};
    _ownLists = [
      for (final list in _progress.loadOwnLists())
        WordList(
          id: list.id,
          title: list.title,
          level: Word.ownLevel,
          words: [for (final id in list.wordIds) ?wordById(id)],
        ),
    ];
  }

  Word? wordById(int id) {
    return _wordsById[id] ?? _ownWords[id];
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

  int placeInStory(WordList list, ReadingText text) {
    final place = _progress.loadStoryPlace(list.id, text.code);
    return place < text.sentences.length ? place : 0;
  }

  void keepPlaceInStory(WordList list, ReadingText text, int place) {
    _progress.saveStoryPlace(list.id, text.code, place);
  }

  ReadingText _remember(WordList list, ReadingText text) {
    _progress.saveReadStory(list.id, text.code, _clock());
    return text;
  }

  StudySettings get settings {
    return _settings;
  }

  DateTime get now {
    return _clock();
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
    return _book.streakOn(today, practiced: _practice.days);
  }

  int get bestStreak {
    return _book.bestStreak(practiced: _practice.days);
  }

  int answersOn(CalendarDay day) {
    return _book.activityOn(day).answers + _practice.answersOn(day);
  }

  double? accuracyOf(StudyMode mode) {
    return _book.countOf(mode).share;
  }

  List<int> reviewForecast({int days = 7}) {
    return _book.dueByDay(
      today,
      days: days,
      modes: _settings.lessonModes,
      includes: (id) {
        return wordById(id) != null;
      },
    );
  }

  List<Word> hardWords({int limit = 30}) {
    return [for (final id in _book.hardWords(limit: limit)) ?wordById(id)];
  }

  List<Word> phraseWords({int limit = 6}) {
    final recent = [for (final id in _book.recentWords()) ?wordById(id)];
    return [...recent, ...courseWords]
        .where((word) {
          return word.exampleChinese.length > _shortPhrase;
        })
        .toSet()
        .take(limit)
        .toList();
  }

  int mistakesIn(Word word) {
    return _book.mistakesIn(word.id);
  }

  LearningPlan planFor(List<Word> words) {
    return _planner.practice(words: words, modes: _settings.lessonModes);
  }

  LearningPlan hardPlan() {
    return planFor(hardWords());
  }

  PracticeLog get practiceLog {
    return _practice;
  }

  void recordPractice(
    PracticeKind kind, {
    required String topic,
    required bool passed,
  }) {
    _practice.add(
      _progress.recordPractice(
        kind: kind,
        topic: topic,
        passed: passed,
        moment: _clock(),
      ),
    );
    notifyListeners();
  }

  Map<String, DateTime> get seals {
    return Map.unmodifiable(_seals);
  }

  StudyFacts get facts {
    return StudyFacts(
      words: learnedHere(),
      tones: learnedHere(StudyMode.tones),
      written: learnedHere(StudyMode.writing),
      spoken: learnedHere(StudyMode.pronunciation),
      answers: _book.totalAnswers,
      bestRun: _book.bestRun,
      bestStreak: bestStreak,
      nightAnswers: _book.nightAnswers,
      dawnAnswers: _book.dawnAnswers,
      stories: _progress.loadReadStories().where((code) {
        return code != TextStudio.phrasesCode;
      }).length,
      tonePairs: _practice.of(PracticeKind.tonePair).passed,
      phrases: _practice.of(PracticeKind.phrase).passed,
      gaps: _practice.of(PracticeKind.gap).passed,
      hearings: _practice.of(PracticeKind.hearing).passed,
      speeches: _practice.of(PracticeKind.speaking).passed,
      exams: _practice.of(PracticeKind.exam).passed,
      bestExam: bestExam(),
      surprises: _practice.of(PracticeKind.surprise).answers,
      ownWords: {
        for (final list in _ownLists)
          for (final word in list.words) word.id,
      }.length,
      listShares: {
        for (final list in _levelLists) list.id: _learnedShare(list),
        for (final collection in collections)
          collection.code: _learnedShare(collection.everything),
      },
    );
  }

  int _learnedShare(WordList list) {
    final learned = list.words.where((word) {
      final status = _book.statusOf(word.id, StudyMode.meaning);
      return status == WordStatus.learned || status == WordStatus.known;
    });
    return learned.length * 100 ~/ list.words.length;
  }

  static String examTopic(int level, int score) {
    return 'hsk$level:$score';
  }

  int bestExam([int? level]) {
    var best = 0;
    for (final topic in _practice.topicsOf(PracticeKind.exam)) {
      final parts = topic.split(':');
      if (level == null || parts.first == 'hsk$level') {
        best = max(best, int.tryParse(parts.last) ?? 0);
      }
    }
    return best;
  }

  List<Achievement> collectSeals() {
    final facts = this.facts;
    final earned = Achievement.all.where((achievement) {
      return !_seals.containsKey(achievement.code) &&
          achievement.isEarned(facts);
    }).toList();
    final moment = _clock();
    for (final achievement in earned) {
      _seals[achievement.code] = moment;
      _progress.saveSeal(achievement.code, moment);
    }
    if (earned.isNotEmpty) {
      notifyListeners();
    }
    return earned;
  }

  int get totalAnswers {
    return _book.totalAnswers;
  }

  int get totalPassed {
    return _book.totalPassed;
  }

  int get masteredTotal {
    return courseWords.where(_planner.isMastered).length;
  }

  int get courseTotal {
    return levels.fold(0, (sum, level) {
      return sum + levelProgress(level).total;
    });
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

  bool isMastered(Word word, [StudyMode mode = StudyMode.meaning]) {
    return _planner.isMastered(word, mode);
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
      for (final list in [
        ..._levelLists,
        ..._topicLists,
        ..._collectionLists,
        ..._ownLists,
      ])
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

  static Map<String, List<Word>> _groupedByHanzi(List<Word> words) {
    final groups = <String, List<Word>>{};
    for (final word in words) {
      groups
          .putIfAbsent(word.hanzi, () {
            return [];
          })
          .add(word);
    }
    return groups;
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
    final words = <int, Word>{};
    final unknown = <String>{};
    for (final line in WordImport.parse(text)) {
      final word = _wordFromLine(line);
      if (word == null) {
        unknown.add(line.hanzi);
      } else {
        words.putIfAbsent(word.id, () {
          return word;
        });
      }
    }
    return ImportResult(
      words: words.values.toList(),
      unknown: unknown.toList(),
    );
  }

  Word? _wordFromLine(ImportedLine line) {
    final known = studyWordsFor(line.hanzi);
    if (known.isNotEmpty) {
      return _closestReading(known, line.pinyin);
    }
    final entry = _content.findEntry(line.hanzi);
    final hanzi = entry?.simplified ?? line.hanzi;
    if (hanzi != line.hanzi) {
      final simplified = studyWordsFor(hanzi);
      if (simplified.isNotEmpty) {
        return _closestReading(simplified, line.pinyin);
      }
    }
    if (line.gloss.isEmpty && entry != null) {
      return wordFromEntry(entry);
    }
    final gloss = line.gloss.isEmpty ? line.foreignGloss : line.gloss;
    if (gloss.isEmpty) {
      return null;
    }
    final pinyin = TypedPinyin.hasTones(line.pinyin)
        ? line.pinyin
        : entry?.pinyin ?? _readingOf(hanzi) ?? line.pinyin;
    return Word(
      id: Word.ownIdFor(hanzi, pinyin),
      hanzi: hanzi,
      traditional: entry?.traditional ?? line.hanzi,
      pinyin: pinyin,
      level: Word.ownLevel,
      gloss: gloss,
    );
  }

  String? _readingOf(String hanzi) {
    final parts = _analyzer.analyze(hanzi);
    if (parts.any((part) => part.pinyin.isEmpty)) {
      return null;
    }
    return parts.map((part) => part.pinyin).join(' ');
  }

  static Word _closestReading(List<Word> words, String pinyin) {
    final wanted = TypedPinyin.compact(pinyin);
    return words.firstWhere(
      (word) {
        return TypedPinyin.compact(word.pinyin) == wanted;
      },
      orElse: () {
        return words.first;
      },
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

  CalendarDay? get finishDay {
    final fresh = _wordsByPriority().where((word) {
      return _planner.statusOf(word, mainMode) == WordStatus.fresh;
    }).length;
    if (fresh == 0) {
      return null;
    }
    final later = max(0, fresh - remainingToday);
    return today.plusDays((later / _settings.dailyGoal).ceil());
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
    _practice = PracticeLog();
    _seals = {};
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
      matcher: _strokeMatcher,
    );
  }

  WritingExercise practiceFor(List<CharacterStrokes> characters) {
    return WritingExercise(
      characters: characters,
      startsWithOutline: true,
      matcher: _strokeMatcher,
    );
  }

  StrokeMatcher get _strokeMatcher {
    if (_settings.strokeRule == StrokeRule.lenient) {
      return const StrokeMatcher.forgiving();
    }
    return const StrokeMatcher(leniency: 1.2);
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
      return !word.isOwn && !word.isFromCollection;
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
      parts: [
        for (final part in _analyzer.analyze(
          word.exampleChinese,
          usesDictionary: false,
        ))
          part.text,
      ],
    );
  }

  List<DictionaryEntry> search(String query) {
    return _content.search(query);
  }

  List<Word> studyWordsFor(String hanzi) {
    return _wordsByHanzi[hanzi] ?? const [];
  }
}
