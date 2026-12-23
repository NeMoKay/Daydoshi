import 'progress_book.dart';
import 'study_event.dart';
import 'study_settings.dart';
import 'word.dart';

class LearningPlan {
  const LearningPlan({
    required this.repeats,
    required this.unfinished,
    required this.fresh,
  });

  final List<Word> repeats;
  final List<Word> unfinished;
  final List<Word> fresh;

  List<Word> get newWords {
    return [...unfinished, ...fresh];
  }

  List<Word> get allWords {
    return [...repeats, ...unfinished, ...fresh];
  }

  bool get isEmpty {
    return repeats.isEmpty && unfinished.isEmpty && fresh.isEmpty;
  }
}

class LearningPlanner {
  const LearningPlanner({
    required this.book,
    required this.settings,
    required this.mode,
  });

  final ProgressBook book;
  final StudySettings settings;
  final StudyMode mode;

  WordStatus statusOf(Word word) {
    final status = book.statusOf(word.id, mode);
    final coveredByLevel =
        word.level <= settings.knownLevel &&
        !book.isReturnedToStudy(word.id, mode);
    if (status == WordStatus.fresh && coveredByLevel) {
      return WordStatus.known;
    }
    return status;
  }

  bool isMastered(Word word) {
    final status = statusOf(word);
    return status == WordStatus.learned || status == WordStatus.known;
  }

  LearningPlan build({
    required List<Word> words,
    required DateTime now,
    required int newLimit,
  }) {
    final repeats = <Word>[];
    final unfinished = <Word>[];
    final fresh = <Word>[];
    for (final word in words) {
      switch (statusOf(word)) {
        case WordStatus.known:
          break;
        case WordStatus.learned:
          if (book.isDue(word.id, mode, now)) {
            repeats.add(word);
          }
        case WordStatus.learning:
          unfinished.add(word);
        case WordStatus.fresh:
          fresh.add(word);
      }
    }
    repeats.sort(_compareByDue);
    final freshLimit = (newLimit - unfinished.length).clamp(0, fresh.length);
    return LearningPlan(
      repeats: repeats,
      unfinished: unfinished,
      fresh: fresh.take(freshLimit).toList(),
    );
  }

  int _compareByDue(Word left, Word right) {
    final leftDue = book.progressOf(left.id, mode)!.card!.due;
    final rightDue = book.progressOf(right.id, mode)!.card!.due;
    final byDue = leftDue.compareTo(rightDue);
    if (byDue != 0) {
      return byDue;
    }
    return left.id.compareTo(right.id);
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
    return (word.id * 7919) % 10007;
  }
}
