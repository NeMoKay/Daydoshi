import 'package:fsrs/fsrs.dart';

import 'calendar_day.dart';
import 'study_event.dart';

enum WordStatus { fresh, learning, learned, known }

class WordProgress {
  Card? card;
  bool markedKnown = false;
  bool returnedToStudy = false;
  DateTime? learnedAt;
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
  final Set<String> _appliedEvents = {};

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

  int streakOn(CalendarDay today) {
    var day = today;
    if (activityOn(day).answers == 0) {
      day = day.plusDays(-1);
    }
    var streak = 0;
    while (activityOn(day).answers > 0) {
      streak += 1;
      day = day.plusDays(-1);
    }
    return streak;
  }

  int get totalAnswers {
    return _activity.values.fold(0, (sum, day) => sum + day.answers);
  }

  int get totalPassed {
    return _activity.values.fold(0, (sum, day) => sum + day.passed);
  }
}
