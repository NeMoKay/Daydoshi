import 'package:flutter/foundation.dart';

import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../domain/calendar_day.dart';
import '../domain/dictionary_entry.dart';
import '../domain/learning_plan.dart';
import '../domain/progress_book.dart';
import '../domain/study_event.dart';
import '../domain/study_session.dart';
import '../domain/study_settings.dart';
import '../domain/word.dart';
import '../domain/word_list.dart';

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

class StudyController extends ChangeNotifier {
  StudyController({
    required this._content,
    required this._progress,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    final words = _content.loadWords();
    _words = LearningPlanner.inLearningOrder(words);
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
    _settings = _progress.loadSettings();
    _favourites = _progress.loadFavouriteLists();
    _book = ProgressBook.replay(_progress.loadEvents());
  }

  static const StudyMode mode = StudyMode.meaning;
  static const List<int> levels = [1, 2, 3, 4];

  final ContentRepository _content;
  final ProgressRepository _progress;
  final DateTime Function() _clock;

  late final List<Word> _words;
  late final List<WordList> _topicLists;
  late final List<WordList> _levelLists;
  late final ProgressBook _book;
  late StudySettings _settings;
  late Set<String> _favourites;

  StudySettings get settings {
    return _settings;
  }

  CalendarDay get today {
    return CalendarDay.of(_clock());
  }

  LearningPlanner get _planner {
    return LearningPlanner(book: _book, settings: _settings, mode: mode);
  }

  int get learnedToday {
    return _book.activityOn(today).learned;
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

  int get learnedHere {
    return _words.where((word) {
      return _book.statusOf(word.id, mode) == WordStatus.learned;
    }).length;
  }

  DayActivity activityOn(CalendarDay day) {
    return _book.activityOn(day);
  }

  WordStatus statusOf(Word word) {
    return _planner.statusOf(word);
  }

  bool isMastered(Word word) {
    return _planner.isMastered(word);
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

  List<WordList> get favouriteLists {
    final byId = {
      for (final list in [..._levelLists, ..._topicLists]) list.id: list,
    };
    return [for (final id in _favourites) ?byId[id]];
  }

  bool isFavourite(WordList list) {
    return _favourites.contains(list.id);
  }

  void toggleFavourite(WordList list) {
    if (_favourites.remove(list.id)) {
      _progress.removeFavouriteList(list.id);
    } else {
      _favourites.add(list.id);
      _progress.addFavouriteList(list.id, _clock());
    }
    notifyListeners();
  }

  List<Word> _wordsByPriority() {
    final ordered = <Word>{};
    for (final list in favouriteLists) {
      ordered.addAll(LearningPlanner.inLearningOrder(list.words));
    }
    ordered.addAll(_words.where(_belongsToCurrentCourse));
    return ordered.toList();
  }

  bool _belongsToCurrentCourse(Word word) {
    return word.level <= _settings.targetLevel ||
        statusOf(word) != WordStatus.fresh;
  }

  bool get isTargetLevelComplete {
    final progress = levelProgress(_settings.targetLevel);
    return progress.mastered == progress.total;
  }

  LearningPlan todayPlan() {
    return _planner.build(
      words: _wordsByPriority(),
      now: _clock(),
      newLimit: remainingToday,
    );
  }

  LearningPlan extraPlan() {
    return _planner.build(
      words: _wordsByPriority(),
      now: _clock(),
      newLimit: _settings.dailyGoal,
    );
  }

  LearningPlan listPlan(WordList list) {
    final limit = remainingToday == 0 ? _settings.dailyGoal : remainingToday;
    return _planner.build(
      words: LearningPlanner.inLearningOrder(list.words),
      now: _clock(),
      newLimit: limit,
    );
  }

  void answer(StudySession session, {required bool passed}) {
    final word = session.current;
    if (word == null) {
      return;
    }
    _record(word: word, kind: StudyEventKind.answer, passed: passed);
    session.resolveCurrent(
      passed: passed,
      settled: _book.isSettled(word.id, mode),
    );
    notifyListeners();
  }

  void markCurrentKnown(StudySession session) {
    final word = session.current;
    if (word == null) {
      return;
    }
    _record(word: word, kind: StudyEventKind.markKnown, passed: true);
    session.skipCurrent();
    notifyListeners();
  }

  void setKnown(Word word, {required bool known}) {
    _record(
      word: word,
      kind: known ? StudyEventKind.markKnown : StudyEventKind.unmarkKnown,
      passed: known,
    );
    notifyListeners();
  }

  void _record({
    required Word word,
    required StudyEventKind kind,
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

  void changeSettings(StudySettings Function(StudySettings current) change) {
    _settings = change(_settings);
    _progress.saveSettings(_settings);
    notifyListeners();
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
