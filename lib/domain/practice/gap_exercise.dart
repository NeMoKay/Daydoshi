import 'dart:math';

import '../analysis/sentence_part.dart';
import '../word.dart';
import '../word_example.dart';

class GapExercise {
  const GapExercise({
    required this.example,
    required this.word,
    required this.before,
    required this.after,
    required this.options,
  });

  static const int optionCount = 4;
  static final RegExp _senses = RegExp('[;,()]');

  final WordExample example;
  final Word word;
  final String before;
  final String after;
  final List<Word> options;

  static GapExercise? build({
    required Word word,
    required WordExample example,
    required Iterable<Word> pool,
    required Random random,
  }) {
    final place = example.parts.indexOf(word.hanzi);
    if (place < 0) {
      return null;
    }
    final fitting = pool.where((other) {
      return _confuses(word, other, example.chinese);
    }).toList()..shuffle(random);
    fitting.sort((left, right) {
      return _distance(word, left).compareTo(_distance(word, right));
    });
    final options = <Word>[word];
    for (final other in fitting) {
      final repeated = options.any((option) {
        return option.hanzi == other.hanzi || _sameSense(option, other);
      });
      if (!repeated) {
        options.add(other);
      }
      if (options.length == optionCount) {
        break;
      }
    }
    if (options.length < optionCount) {
      return null;
    }
    options.shuffle(random);
    return GapExercise(
      example: example,
      word: word,
      before: example.parts.take(place).join(),
      after: example.parts.skip(place + 1).join(),
      options: options,
    );
  }

  static bool _confuses(Word word, Word other, String sentence) {
    return other.id != word.id &&
        !sentence.contains(other.hanzi) &&
        WordKind.parse(other.kinds).first == WordKind.parse(word.kinds).first &&
        !_sameSense(word, other);
  }

  static int _distance(Word word, Word other) {
    final length = (word.hanzi.length - other.hanzi.length).abs();
    final level = (word.level - other.level).abs();
    return length * 2 + level;
  }

  static bool _sameSense(Word left, Word right) {
    final senses = _sensesOf(left);
    return _sensesOf(right).any(senses.contains);
  }

  static Set<String> _sensesOf(Word word) {
    return {
      for (final sense in word.gloss.toLowerCase().split(_senses))
        if (sense.trim().isNotEmpty) sense.trim(),
    };
  }
}
