import 'dart:math';

import '../syllable.dart';
import '../tone_exercise.dart';
import '../word.dart';
import 'practice_log.dart';

class TonePair {
  const TonePair(this.first, this.second);

  static const List<int> firsts = [1, 2, 3, 4];
  static const List<int> seconds = [1, 2, 3, 4, Syllable.neutralTone];

  static final List<TonePair> all = [
    for (final first in firsts)
      for (final second in seconds) TonePair(first, second),
  ];

  final int first;
  final int second;

  static TonePair? of(Word word) {
    if (word.characters.length != 2 || word.hanzi.length != 2) {
      return null;
    }
    final syllables = ToneExercise.of(word).syllables;
    if (syllables.length != 2 || !firsts.contains(syllables.first.tone)) {
      return null;
    }
    return TonePair(syllables.first.tone, syllables.last.tone);
  }

  String get code {
    return '$first$second';
  }

  TonePair get spoken {
    if (first == 3 && second == 3) {
      return const TonePair(2, 3);
    }
    return this;
  }

  bool soundsLike(TonePair other) {
    return spoken == other.spoken;
  }

  @override
  bool operator ==(Object other) {
    return other is TonePair && other.first == first && other.second == second;
  }

  @override
  int get hashCode {
    return Object.hash(first, second);
  }

  @override
  String toString() {
    return '$first-$second';
  }
}

class TonePairQuestion {
  TonePairQuestion(this.word)
    : pair = TonePair.of(word)!,
      heard = _heardIn(word);

  final Word word;
  final TonePair pair;
  final TonePair heard;
  final List<int> _chosen = [];

  static TonePair _heardIn(Word word) {
    final spoken = ToneExercise.of(word).spoken;
    return TonePair(spoken.first.tone, spoken.last.tone);
  }

  int? chosenAt(int position) {
    return position < _chosen.length ? _chosen[position] : null;
  }

  int get position {
    return _chosen.length;
  }

  bool get isComplete {
    return _chosen.length == 2;
  }

  TonePair? get answer {
    if (!isComplete) {
      return null;
    }
    return TonePair(_chosen.first, _chosen.last);
  }

  bool get isRight {
    final answer = this.answer;
    if (answer == null) {
      return false;
    }
    return answer == pair || answer.soundsLike(heard);
  }

  void choose(int tone) {
    if (!isComplete) {
      _chosen.add(tone);
    }
  }

  void undo() {
    if (_chosen.isNotEmpty && !isComplete) {
      _chosen.removeLast();
    }
  }
}

class TonePairTrainer {
  TonePairTrainer({
    required Iterable<Word> words,
    required this.log,
    Random? random,
  }) : _random = random ?? Random() {
    for (final word in words) {
      final pair = TonePair.of(word);
      if (pair != null) {
        _words
            .putIfAbsent(pair, () {
              return [];
            })
            .add(word);
      }
    }
  }

  static const int lessonSize = 12;
  static const double _unknownWeight = 3;
  static const double _weakness = 6;

  final PracticeLog log;
  final Random _random;
  final Map<TonePair, List<Word>> _words = {};

  int wordsOf(TonePair pair) {
    return _words[pair]?.length ?? 0;
  }

  double? shareOf(TonePair pair) {
    return log.about(PracticeKind.tonePair, pair.code).share;
  }

  double weightOf(TonePair pair) {
    final share = shareOf(pair);
    if (share == null) {
      return _unknownWeight;
    }
    return 1 + _weakness * (1 - share);
  }

  TonePair? get weakest {
    TonePair? found;
    for (final pair in _words.keys) {
      final share = shareOf(pair);
      if (share == null || share == 1) {
        continue;
      }
      if (found == null || share < shareOf(found)!) {
        found = pair;
      }
    }
    return found;
  }

  List<TonePairQuestion> lesson({TonePair? only}) {
    final left = {
      for (final entry in _words.entries)
        if (only == null || entry.key == only) entry.key: List.of(entry.value),
    };
    final questions = <TonePairQuestion>[];
    TonePair? last;
    while (questions.length < lessonSize && left.isNotEmpty) {
      final pairs = left.keys.where((pair) {
        return left.length == 1 || pair != last;
      }).toList();
      final pair = _pick(pairs);
      final words = left[pair]!;
      questions.add(
        TonePairQuestion(words.removeAt(_random.nextInt(words.length))),
      );
      if (words.isEmpty) {
        left.remove(pair);
      }
      last = pair;
    }
    return questions;
  }

  TonePair _pick(List<TonePair> pairs) {
    final total = pairs.fold<double>(0, (sum, pair) {
      return sum + weightOf(pair);
    });
    var place = _random.nextDouble() * total;
    for (final pair in pairs) {
      place -= weightOf(pair);
      if (place <= 0) {
        return pair;
      }
    }
    return pairs.last;
  }
}
