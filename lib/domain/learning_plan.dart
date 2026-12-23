import 'progress_book.dart';
import 'study_event.dart';
import 'study_settings.dart';
import 'study_task.dart';
import 'word.dart';

class LearningPlan {
  const LearningPlan({required this.repeats, required this.studies});

  final List<StudyTask> repeats;
  final List<StudyTask> studies;

  List<Word> get repeatWords {
    return _wordsOf(repeats);
  }

  List<Word> get newWords {
    return _wordsOf(studies);
  }

  List<StudyTask> get tasks {
    return [...repeats, ...studies];
  }

  List<Word> get words {
    return _wordsOf(tasks);
  }

  bool get isEmpty {
    return repeats.isEmpty && studies.isEmpty;
  }

  static List<Word> _wordsOf(List<StudyTask> tasks) {
    final byId = <int, Word>{};
    for (final task in tasks) {
      byId.putIfAbsent(task.word.id, () {
        return task.word;
      });
    }
    return byId.values.toList();
  }
}

class LearningPlanner {
  const LearningPlanner({
    required this.book,
    required this.settings,
    required this.supports,
  });

  static const int groupSize = 4;
  static const int practiceSize = 20;

  final ProgressBook book;
  final StudySettings settings;
  final bool Function(Word word, StudyMode mode) supports;

  WordStatus statusOf(Word word, [StudyMode mode = StudyMode.meaning]) {
    final status = book.statusOf(word.id, mode);
    final coveredByLevel =
        mode == StudyMode.meaning &&
        !word.isOwn &&
        word.level <= settings.knownLevel &&
        !book.isReturnedToStudy(word.id, mode);
    if (status == WordStatus.fresh && coveredByLevel) {
      return WordStatus.known;
    }
    return status;
  }

  bool isMastered(Word word, [StudyMode mode = StudyMode.meaning]) {
    final status = statusOf(word, mode);
    return status == WordStatus.learned || status == WordStatus.known;
  }

  LearningPlan build({
    required List<Word> words,
    required List<StudyMode> modes,
    required DateTime now,
    required int newLimit,
  }) {
    final repeats = <StudyTask>[];
    final unfinished = <Word>[];
    final fresh = <Word>[];
    for (final word in words) {
      final available = _modesFor(word, modes);
      if (available.isEmpty) {
        continue;
      }
      for (final mode in available) {
        if (_isDue(word, mode, now)) {
          repeats.add(StudyTask(word: word, mode: mode));
        }
      }
      if (_hasStatus(word, available, WordStatus.learning)) {
        unfinished.add(word);
      } else if (statusOf(word, available.first) != WordStatus.known &&
          _hasStatus(word, available, WordStatus.fresh)) {
        fresh.add(word);
      }
    }
    repeats.sort(_compareByDue);
    final freshLimit = (newLimit - unfinished.length).clamp(0, fresh.length);
    return LearningPlan(
      repeats: repeats,
      studies: _alternating([...unfinished, ...fresh.take(freshLimit)], modes),
    );
  }

  LearningPlan practice({
    required List<Word> words,
    required List<StudyMode> modes,
  }) {
    final tasks = <StudyTask>[];
    for (final word in words) {
      for (final mode in _modesFor(word, modes)) {
        tasks.add(StudyTask(word: word, mode: mode));
      }
    }
    tasks.sort(_compareByDue);
    return LearningPlan(
      repeats: tasks.take(practiceSize).toList(),
      studies: const [],
    );
  }

  List<StudyMode> _modesFor(Word word, List<StudyMode> modes) {
    return modes.where((mode) {
      return supports(word, mode);
    }).toList();
  }

  bool _isDue(Word word, StudyMode mode, DateTime now) {
    return statusOf(word, mode) == WordStatus.learned &&
        book.isDue(word.id, mode, now);
  }

  bool _hasStatus(Word word, List<StudyMode> modes, WordStatus status) {
    return modes.any((mode) {
      return statusOf(word, mode) == status;
    });
  }

  bool _needsStudy(Word word, StudyMode mode) {
    final status = statusOf(word, mode);
    return status == WordStatus.fresh || status == WordStatus.learning;
  }

  List<StudyTask> _alternating(List<Word> words, List<StudyMode> modes) {
    final tasks = <StudyTask>[];
    for (var start = 0; start < words.length; start += groupSize) {
      final group = words.skip(start).take(groupSize).toList();
      for (var round = 0; round < modes.length; round += 1) {
        for (var index = 0; index < group.length; index += 1) {
          final mode = modes[_modeIndex(round, index, modes.length)];
          final word = group[index];
          if (supports(word, mode) && _needsStudy(word, mode)) {
            tasks.add(StudyTask(word: word, mode: mode));
          }
        }
      }
    }
    return tasks;
  }

  static int _modeIndex(int round, int index, int modeCount) {
    if (modeCount == 1 || round > 1) {
      return round;
    }
    return (round + index) % 2;
  }

  int _compareByDue(StudyTask left, StudyTask right) {
    final leftDue = book.dueOf(left.word.id, left.mode);
    final rightDue = book.dueOf(right.word.id, right.mode);
    if (leftDue != null && rightDue != null) {
      final byDue = leftDue.compareTo(rightDue);
      if (byDue != 0) {
        return byDue;
      }
    } else if (leftDue != null) {
      return -1;
    } else if (rightDue != null) {
      return 1;
    }
    final byWord = left.word.id.compareTo(right.word.id);
    if (byWord != 0) {
      return byWord;
    }
    return left.mode.index.compareTo(right.mode.index);
  }

  static List<Word> inLearningOrder(Iterable<Word> words) {
    final ordered = words.toList();
    ordered.sort((left, right) {
      if (left.level != right.level) {
        return left.level.compareTo(right.level);
      }
      final byShuffle = _shuffleKey(left).compareTo(_shuffleKey(right));
      if (byShuffle != 0) {
        return byShuffle;
      }
      return left.id.compareTo(right.id);
    });
    return ordered;
  }

  static int _shuffleKey(Word word) {
    if (word.isOwn) {
      return 0;
    }
    return (word.id * 7919) % 10007;
  }
}
