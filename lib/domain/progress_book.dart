import 'dart:math';

import 'package:fsrs/fsrs.dart';

import 'calendar_day.dart';
import 'study_event.dart';

enum WordStatus { fresh, learning, learned, known }

class WordProgress {
  static const int calmRun = 4;

  Card? card;
  bool markedKnown = false;
  bool returnedToStudy = false;
  DateTime? learnedAt;
  DateTime? answeredAt;
  int answers = 0;
  int mistakes = 0;
  int rightRun = 0;

  bool get isHard {
    return mistakes > 1 && rightRun < calmRun && !markedKnown;
  }

  double get hardness {
    return mistakes / (answers + 2);
  }
}

class ModeCount {
  int answers = 0;
  int passed = 0;

  double? get share {
    return answers == 0 ? null : passed / answers;
  }
}

class DayActivity {
  int answers = 0;
  int passed = 0;
  final Map<StudyMode, int> _learned = {};

  int get learned {
    return learnedIn(StudyMode.meaning);
  }

  int learnedIn(StudyMode mode) {
    return _learned[mode] ?? 0;
  }

  void addLearned(StudyMode mode) {
    _learned[mode] = learnedIn(mode) + 1;
  }
}

class ProgressBook {
  ProgressBook();

  factory ProgressBook.replay(Iterable<StudyEvent> events) {
    final ordered = events.toList();
    ordered.sort(_compareEvents);
    final book = ProgressBook();
    for (final event in ordered) {
      book.apply(event);
    }
    return book;
  }

  static int _compareEvents(StudyEvent left, StudyEvent right) {
    final byTime = left.createdAt.compareTo(right.createdAt);
    if (byTime != 0) {
      return byTime;
    }
    return left.id.compareTo(right.id);
  }

  final Scheduler _scheduler = Scheduler(
    learningSteps: const [Duration(minutes: 1), Duration(minutes: 10)],
    relearningSteps: const [Duration(minutes: 10)],
    enableFuzzing: false,
  );

  final Map<StudyMode, Map<int, WordProgress>> _progress = {
    for (final mode in StudyMode.values) mode: <int, WordProgress>{},
  };
  final Map<CalendarDay, DayActivity> _activity = {};
  final Map<StudyMode, ModeCount> _counts = {
    for (final mode in StudyMode.values) mode: ModeCount(),
  };
  final Set<String> _appliedEvents = {};
  int _run = 0;
  int _bestRun = 0;
  int _nightAnswers = 0;
  int _dawnAnswers = 0;

  void apply(StudyEvent event) {
    if (!_appliedEvents.add(event.id)) {
      return;
    }
    final progress = _progress[event.mode]!.putIfAbsent(
      event.wordId,
      WordProgress.new,
    );
    switch (event.kind) {
      case StudyEventKind.markKnown:
        progress.markedKnown = true;
        progress.returnedToStudy = false;
      case StudyEventKind.unmarkKnown:
        progress.markedKnown = false;
        progress.returnedToStudy = true;
      case StudyEventKind.answer:
        _applyAnswer(progress, event);
    }
  }

  void _applyAnswer(WordProgress progress, StudyEvent event) {
    final moment = event.createdAt.toUtc();
    final card = progress.card ?? Card(cardId: event.wordId, due: moment);
    final rating = event.passed ? Rating.good : Rating.again;
    final result = _scheduler.reviewCard(card, rating, reviewDateTime: moment);
    progress.card = result.card;
    progress.markedKnown = false;
    progress.answeredAt = event.createdAt;

    _countAnswer(progress, event);

    final day = _activity.putIfAbsent(
      CalendarDay.of(event.createdAt),
      DayActivity.new,
    );
    day.answers += 1;
    if (event.passed) {
      day.passed += 1;
    }
    if (progress.learnedAt == null && result.card.state == State.review) {
      progress.learnedAt = event.createdAt;
      day.addLearned(event.mode);
    }
  }

  void _countAnswer(WordProgress progress, StudyEvent event) {
    final count = _counts[event.mode]!;
    count.answers += 1;
    progress.answers += 1;
    if (event.passed) {
      count.passed += 1;
      progress.rightRun += 1;
      _run += 1;
      _bestRun = max(_bestRun, _run);
    } else {
      progress.mistakes += 1;
      progress.rightRun = 0;
      _run = 0;
    }
    final hour = event.createdAt.toLocal().hour;
    if (hour < 4 || hour == 23) {
      _nightAnswers += 1;
    } else if (hour < 8) {
      _dawnAnswers += 1;
    }
  }

  ModeCount countOf(StudyMode mode) {
    return _counts[mode]!;
  }

  int get bestRun {
    return _bestRun;
  }

  int get nightAnswers {
    return _nightAnswers;
  }

  int get dawnAnswers {
    return _dawnAnswers;
  }

  List<int> hardWords({int limit = 30}) {
    final hardness = <int, double>{};
    for (final words in _progress.values) {
      for (final MapEntry(key: id, value: progress) in words.entries) {
        if (progress.isHard) {
          hardness[id] = max(hardness[id] ?? 0, progress.hardness);
        }
      }
    }
    final ids = hardness.keys.toList();
    ids.sort((left, right) {
      final byHardness = hardness[right]!.compareTo(hardness[left]!);
      return byHardness == 0 ? left.compareTo(right) : byHardness;
    });
    return ids.take(limit).toList();
  }

  List<int> recentWords() {
    final moments = <int, DateTime>{};
    for (final words in _progress.values) {
      for (final MapEntry(key: id, value: progress) in words.entries) {
        final moment = progress.answeredAt;
        final known = moments[id];
        if (moment != null && (known == null || known.isBefore(moment))) {
          moments[id] = moment;
        }
      }
    }
    final ids = moments.keys.toList();
    ids.sort((left, right) {
      final byMoment = moments[right]!.compareTo(moments[left]!);
      return byMoment == 0 ? left.compareTo(right) : byMoment;
    });
    return ids;
  }

  int mistakesIn(int wordId) {
    return _progress.values.fold(0, (sum, words) {
      return sum + (words[wordId]?.mistakes ?? 0);
    });
  }

  List<int> dueByDay(
    CalendarDay today, {
    required int days,
    required Iterable<StudyMode> modes,
    required bool Function(int wordId) includes,
  }) {
    final counts = List.filled(days, 0);
    final places = {
      for (var index = 0; index < days; index += 1)
        today.plusDays(index): index,
    };
    for (final mode in modes) {
      for (final MapEntry(key: id, value: progress)
          in _progress[mode]!.entries) {
        final card = progress.card;
        final waits = card != null && !progress.markedKnown && includes(id);
        if (!waits) {
          continue;
        }
        final day = CalendarDay.of(card.due);
        final place = day.compareTo(today) < 0 ? 0 : places[day];
        if (place != null) {
          counts[place] += 1;
        }
      }
    }
    return counts;
  }

  WordProgress? progressOf(int wordId, StudyMode mode) {
    return _progress[mode]![wordId];
  }

  WordStatus statusOf(int wordId, StudyMode mode) {
    final progress = progressOf(wordId, mode);
    if (progress == null) {
      return WordStatus.fresh;
    }
    if (progress.markedKnown) {
      return WordStatus.known;
    }
    if (progress.card == null) {
      return WordStatus.fresh;
    }
    if (progress.learnedAt != null) {
      return WordStatus.learned;
    }
    return WordStatus.learning;
  }

  bool isReturnedToStudy(int wordId, StudyMode mode) {
    return progressOf(wordId, mode)?.returnedToStudy ?? false;
  }

  bool isSettled(int wordId, StudyMode mode) {
    final card = progressOf(wordId, mode)?.card;
    return card != null && card.state == State.review;
  }

  bool isDue(int wordId, StudyMode mode, DateTime now) {
    final progress = progressOf(wordId, mode);
    final card = progress?.card;
    if (progress == null || card == null || progress.markedKnown) {
      return false;
    }
    if (card.state != State.review) {
      return true;
    }
    final dueDay = CalendarDay.of(card.due);
    return dueDay.compareTo(CalendarDay.of(now)) <= 0;
  }

  DateTime? dueOf(int wordId, StudyMode mode) {
    return progressOf(wordId, mode)?.card?.due;
  }

  DayActivity activityOn(CalendarDay day) {
    return _activity[day] ?? DayActivity();
  }

  int streakOn(CalendarDay today, {Set<CalendarDay> practiced = const {}}) {
    bool isBusy(CalendarDay day) {
      return activityOn(day).answers > 0 || practiced.contains(day);
    }

    var day = today;
    if (!isBusy(day)) {
      day = day.plusDays(-1);
    }
    var streak = 0;
    while (isBusy(day)) {
      streak += 1;
      day = day.plusDays(-1);
    }
    return streak;
  }

  int bestStreak({Set<CalendarDay> practiced = const {}}) {
    final days = {..._activity.keys, ...practiced}.toList()..sort();
    var best = 0;
    var streak = 0;
    CalendarDay? last;
    for (final day in days) {
      streak = last != null && last.plusDays(1) == day ? streak + 1 : 1;
      best = max(best, streak);
      last = day;
    }
    return best;
  }

  int get totalAnswers {
    return _activity.values.fold(0, (sum, day) => sum + day.answers);
  }

  int get totalPassed {
    return _activity.values.fold(0, (sum, day) => sum + day.passed);
  }
}
