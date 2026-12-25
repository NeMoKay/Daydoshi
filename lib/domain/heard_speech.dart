import 'dart:math';

import 'syllable.dart';

class HeardSyllable {
  const HeardSyllable({required this.syllable, required this.start});

  final Syllable syllable;
  final double start;
}

class HeardSpeech {
  const HeardSpeech(this.syllables);

  factory HeardSpeech.fromPhones(List<String> phones, List<double> moments) {
    final syllables = <HeardSyllable>[];
    var initial = '';
    var start = 0.0;
    for (var index = 0; index < phones.length; index += 1) {
      if (initial.isEmpty) {
        start = moments[index];
      }
      if (_initials.contains(phones[index])) {
        initial = phones[index];
        continue;
      }
      syllables.add(
        HeardSyllable(
          syllable: Syllable.fromPhones(initial, phones[index]),
          start: start,
        ),
      );
      initial = '';
    }
    return HeardSpeech(syllables);
  }

  static const Set<String> _initials = {
    'b',
    'p',
    'm',
    'f',
    'd',
    't',
    'n',
    'l',
    'g',
    'k',
    'h',
    'j',
    'q',
    'x',
    'zh',
    'ch',
    'sh',
    'r',
    'z',
    'c',
    's',
    'y',
    'w',
  };
  static const double _otherTone = 0.25;
  static const double _otherHalf = 0.55;
  static const double _stranger = 1.1;
  static const double _missing = 0.6;
  static const double _recognizedShare = 0.4;

  final List<HeardSyllable> syllables;

  Syllable? before(int place) {
    return place > 0 ? syllables[place - 1].syllable : null;
  }

  Syllable? after(int place) {
    return place + 1 < syllables.length ? syllables[place + 1].syllable : null;
  }

  double? startOf(int place) {
    return place < syllables.length ? syllables[max(0, place)].start : null;
  }

  List<int?>? match(List<Syllable> expected) {
    final costs = _costs(expected);
    final places = List<int?>.filled(expected.length, null);
    var recognized = 0;
    var row = expected.length;
    var column = syllables.length;
    while (row > 0 && column > 0) {
      final distance = _distance(
        expected[row - 1],
        syllables[column - 1].syllable,
      );
      if (costs[row][column] == costs[row - 1][column - 1] + distance) {
        row -= 1;
        column -= 1;
        places[row] = column;
        if (distance < _stranger) {
          recognized += 1;
        }
      } else if (costs[row][column] == costs[row - 1][column] + _missing) {
        row -= 1;
      } else {
        column -= 1;
      }
    }
    if (recognized < expected.length * _recognizedShare) {
      return null;
    }
    return places;
  }

  List<List<double>> _costs(List<Syllable> expected) {
    final costs = [
      for (var row = 0; row <= expected.length; row += 1)
        [
          for (var column = 0; column <= syllables.length; column += 1)
            (row + column) * _missing,
        ],
    ];
    for (var row = 1; row <= expected.length; row += 1) {
      for (var column = 1; column <= syllables.length; column += 1) {
        final paired =
            costs[row - 1][column - 1] +
            _distance(expected[row - 1], syllables[column - 1].syllable);
        final skipped = min(costs[row - 1][column], costs[row][column - 1]);
        costs[row][column] = min(paired, skipped + _missing);
      }
    }
    return costs;
  }

  static double _distance(Syllable expected, Syllable heard) {
    if (expected.sameSound(heard)) {
      final sameTone =
          expected.tone == heard.tone || expected.dictionaryTone == heard.tone;
      return sameTone ? 0 : _otherTone;
    }
    if (expected.initial == heard.initial || expected.finale == heard.finale) {
      return _otherHalf;
    }
    return _stranger;
  }
}
