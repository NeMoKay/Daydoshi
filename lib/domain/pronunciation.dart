import 'syllable.dart';

class SyllableScore {
  const SyllableScore({required this.expected, required this.heard});

  static const Set<String> _similar = {
    'zh|z',
    'zh|j',
    'z|j',
    'ch|c',
    'ch|q',
    'c|q',
    'sh|s',
    'sh|x',
    's|x',
    'l|r',
    'l|n',
    'f|h',
    'b|p',
    'd|t',
    'g|k',
    'j|q',
    'zh|ch',
    'z|c',
    'an|ang',
    'en|eng',
    'in|ing',
    'ian|iang',
    'uan|uang',
    'un|ong',
    'u|ü',
    'ou|uo',
    'e|o',
    'ei|ai',
  };

  static const List<(String, String)> _tones = [
    ('первый', 'ровный'),
    ('второй', 'вверх'),
    ('третий', 'вниз и вверх'),
    ('четвёртый', 'вниз'),
    ('нейтральный', 'короткий'),
  ];

  final Syllable expected;
  final Syllable? heard;

  bool get isSkipped {
    return heard == null;
  }

  int get sound {
    final heard = this.heard;
    if (heard == null) {
      return 0;
    }
    return _partScore(expected.initial, heard.initial) +
        _partScore(expected.finale, heard.finale);
  }

  bool get hasRightTone {
    final heard = this.heard;
    if (heard == null) {
      return false;
    }
    return expected.tone == heard.tone ||
        expected.dictionaryTone == heard.tone ||
        expected.tone == Syllable.neutralTone;
  }

  int get tone {
    if (isSkipped) {
      return 0;
    }
    if (hasRightTone) {
      return 100;
    }
    final pair = {expected.tone, heard?.tone};
    if (pair.containsAll(const [2, 3])) {
      return 50;
    }
    return 20;
  }

  int get total {
    return ((sound * 3 + tone * 2) / 5).round();
  }

  bool get isExact {
    final heard = this.heard;
    return heard != null && hasRightTone && expected.sameSound(heard);
  }

  static int _partScore(String expected, String heard) {
    if (expected == heard) {
      return 50;
    }
    if (_similar.contains('$expected|$heard') ||
        _similar.contains('$heard|$expected')) {
      return 20;
    }
    return 5;
  }

  String? get advice {
    final remarks = _remarks;
    if (remarks.isEmpty) {
      return null;
    }
    return '${expected.text}: ${remarks.join('; ')}.';
  }

  List<String> get _remarks {
    final heard = this.heard;
    if (heard == null) {
      return const ['слог пропущен'];
    }
    return [
      ?_aboutSound(heard),
      if (!hasRightTone)
        'слышен ${_heardTone(heard.tone)}, '
            'а нужен ${_neededTone(expected.tone)}',
    ];
  }

  String? _aboutSound(Syllable heard) {
    final sameStart = expected.initial == heard.initial;
    final sameEnd = expected.finale == heard.finale;
    if (sameStart && sameEnd) {
      return null;
    }
    if (sameStart) {
      return 'окончание звучит как «${heard.finale}», '
          'а нужно «${expected.finale}»';
    }
    final hasStarts = expected.initial.isNotEmpty && heard.initial.isNotEmpty;
    if (sameEnd && hasStarts) {
      return 'начало звучит как «${heard.initial}», '
          'а нужно «${expected.initial}»';
    }
    return 'звучит как «${heard.plain}», а нужно «${expected.plain}»';
  }

  static String _heardTone(int tone) {
    final (name, shape) = _tones[tone - 1];
    return '$name тон ($shape)';
  }

  static String _neededTone(int tone) {
    final (name, shape) = _tones[tone - 1];
    return '$name ($shape)';
  }
}

class PronunciationReport {
  const PronunciationReport(this.syllables);

  static const int passingScore = 85;

  final List<SyllableScore> syllables;

  int get sound {
    return _average((score) {
      return score.sound;
    });
  }

  int get tone {
    return _average((score) {
      return score.tone;
    });
  }

  int get total {
    return _average((score) {
      return score.total;
    });
  }

  bool get isGood {
    return total >= passingScore;
  }

  List<String> get advice {
    return [for (final score in syllables) ?score.advice];
  }

  List<int> worst(int count) {
    final wrong = [
      for (var index = 0; index < syllables.length; index += 1)
        if (!syllables[index].isExact) index,
    ];
    wrong.sort((left, right) {
      final byScore = syllables[left].total.compareTo(syllables[right].total);
      return byScore == 0 ? left.compareTo(right) : byScore;
    });
    return wrong.take(count).toList()..sort();
  }

  int _average(int Function(SyllableScore score) value) {
    if (syllables.isEmpty) {
      return 0;
    }
    final sum = syllables.fold(0, (total, score) {
      return total + value(score);
    });
    return (sum / syllables.length).round();
  }
}

class PronunciationOptions {
  const PronunciationOptions._();

  static const Map<String, List<String>> _initials = {
    'zh': ['z', 'j', 'ch'],
    'ch': ['c', 'q', 'zh'],
    'sh': ['s', 'x'],
    'z': ['zh', 'j', 'c'],
    'c': ['ch', 'q', 'z'],
    's': ['sh', 'x'],
    'j': ['q', 'zh', 'z'],
    'q': ['j', 'ch', 'c'],
    'x': ['sh', 's'],
    'b': ['p'],
    'p': ['b'],
    'd': ['t'],
    't': ['d'],
    'g': ['k'],
    'k': ['g', 'h'],
    'h': ['f', 'k'],
    'f': ['h'],
    'n': ['l'],
    'l': ['n', 'r'],
    'r': ['l'],
  };
  static const List<List<String>> _finals = [
    ['an', 'ang'],
    ['en', 'eng'],
    ['in', 'ing'],
    ['ian', 'iang'],
    ['uan', 'uang'],
    ['un', 'ong'],
    ['u', 'ü'],
    ['ou', 'uo'],
    ['e', 'o'],
    ['ei', 'ai'],
  ];
  static const int _allTonesLimit = 3;

  static List<List<Syllable>> tones(List<Syllable> expected) {
    if (expected.length > _allTonesLimit) {
      return [
        expected,
        for (var index = 0; index < expected.length; index += 1)
          for (final syllable in _everyTone(expected[index]))
            _replaced(expected, index, syllable),
      ];
    }
    var variants = <List<Syllable>>[[]];
    for (final syllable in expected) {
      variants = [
        for (final variant in variants)
          for (final option in _everyTone(syllable)) [...variant, option],
      ];
    }
    return variants;
  }

  static List<List<Syllable>> sounds(List<Syllable> current, int index) {
    return [
      for (final sound in [current[index], ..._similarTo(current[index])])
        for (final syllable in _everyTone(sound))
          _replaced(current, index, syllable),
    ];
  }

  static List<Syllable> _replaced(
    List<Syllable> syllables,
    int index,
    Syllable syllable,
  ) {
    return [...syllables.take(index), syllable, ...syllables.skip(index + 1)];
  }

  static List<Syllable> _everyTone(Syllable syllable) {
    return [
      for (var tone = 1; tone <= Syllable.neutralTone; tone += 1)
        syllable.copyWith(tone: tone),
    ];
  }

  static List<Syllable> _similarTo(Syllable syllable) {
    return [
      for (final initial in _initials[syllable.initial] ?? const <String>[])
        syllable.copyWith(initial: initial),
      for (final pair in _finals)
        if (pair.contains(syllable.finale))
          syllable.copyWith(
            finale: pair.firstWhere((finale) {
              return finale != syllable.finale;
            }),
          ),
    ];
  }
}
