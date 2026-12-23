class Syllable {
  const Syllable({
    required this.initial,
    required this.finale,
    required this.tone,
    this.erhua = false,
    this.dictionaryTone,
  });

  static const int neutralTone = 5;

  static const Map<int, String> _marked = {
    1: 'āēīōūǖ',
    2: 'áéíóúǘ',
    3: 'ǎěǐǒǔǚ',
    4: 'àèìòùǜ',
  };
  static const String _vowels = 'aeiouü';
  static const Map<String, int> _changeableTones = {'不': 4, '一': 1};
  static const Map<String, int> _nasals = {'ń': 2, 'ň': 3, 'ǹ': 4};
  static final RegExp _shape = RegExp(
    '^(zh|ch|sh|[bpmfdtnlgkhjqxrzcsyw])?'
    '(iang|iong|uang|ueng|ang|eng|ing|ong|ian|iao|uai|uan|üan|ai|ei|ao|ou|an|'
    'en|in|un|ün|ia|ie|iu|ua|uo|ui|üe|ue|er|a|o|e|i|u|ü|ng|n|m)',
  );

  final String initial;
  final String finale;
  final int tone;
  final bool erhua;
  final int? dictionaryTone;

  String get plain {
    return '$initial$finale';
  }

  String get markedFinale {
    return _withMark(finale, tone);
  }

  String get text {
    return '$initial$markedFinale${erhua ? 'r' : ''}';
  }

  Syllable copyWith({
    String? initial,
    String? finale,
    int? tone,
    int? dictionaryTone,
  }) {
    return Syllable(
      initial: initial ?? this.initial,
      finale: finale ?? this.finale,
      tone: tone ?? this.tone,
      erhua: erhua,
      dictionaryTone: dictionaryTone ?? this.dictionaryTone,
    );
  }

  bool sameSound(Syllable other) {
    return initial == other.initial && finale == other.finale;
  }

  static String _withMark(String finale, int tone) {
    final marks = _marked[tone];
    if (marks == null) {
      return finale;
    }
    final position = _markPosition(finale);
    if (position < 0) {
      return finale;
    }
    final mark = marks[_vowels.indexOf(finale[position])];
    return finale.replaceRange(position, position + 1, mark);
  }

  static int _markPosition(String finale) {
    for (final vowel in ['a', 'o', 'e']) {
      final position = finale.indexOf(vowel);
      if (position >= 0) {
        return position;
      }
    }
    for (var index = finale.length - 1; index >= 0; index -= 1) {
      if (_vowels.contains(finale[index])) {
        return index;
      }
    }
    return -1;
  }

  static List<Syllable> split(String pinyin, {int? count}) {
    final reading = pinyin.split(RegExp('[/,;]')).first.trim().toLowerCase();
    final plain = StringBuffer();
    final tones = <int, int>{};
    final breaks = <int>{};
    for (final sign in reading.split('')) {
      final tone = _toneOf(sign);
      final nasal = _nasals[sign];
      if (nasal != null) {
        tones[plain.length] = nasal;
        plain.write('n');
      } else if (tone != null) {
        tones[plain.length] = tone;
        plain.write(_vowels[_marked[tone]!.indexOf(sign)]);
      } else if (RegExp('[a-zü]').hasMatch(sign)) {
        plain.write(sign);
      } else {
        breaks.add(plain.length);
      }
    }
    final parser = _SyllableParser(plain.toString(), tones, breaks);
    if (count != null) {
      final exact = parser.parse(count);
      if (exact != null) {
        return exact;
      }
    }
    for (var length = 1; length <= plain.length; length += 1) {
      final result = parser.parse(length);
      if (result != null) {
        return result;
      }
    }
    return const [];
  }

  static int? _toneOf(String sign) {
    for (final entry in _marked.entries) {
      if (entry.value.contains(sign)) {
        return entry.key;
      }
    }
    return null;
  }

  static List<Syllable> spoken(String hanzi, List<Syllable> syllables) {
    final characters = hanzi.replaceAll(RegExp(r'[^\u3400-\u9fff]'), '');
    final result = List.of(syllables);
    for (var index = result.length - 2; index >= 0; index -= 1) {
      final next = result[index + 1].tone;
      final sign = index < characters.length ? characters[index] : '';
      final tone = result[index].tone;
      if (sign == '不' && tone == 4 && next == 4) {
        result[index] = result[index].copyWith(tone: 2);
      } else if (tone == 3 && next == 3) {
        result[index] = result[index].copyWith(tone: 2, dictionaryTone: 3);
      }
      final own = _changeableTones[sign];
      if (own != null) {
        result[index] = result[index].copyWith(dictionaryTone: own);
      }
    }
    return result;
  }

  @override
  bool operator ==(Object other) {
    return other is Syllable && sameSound(other) && other.tone == tone;
  }

  @override
  int get hashCode {
    return Object.hash(initial, finale, tone);
  }

  @override
  String toString() {
    return text;
  }
}

class _SyllableParser {
  const _SyllableParser(this.text, this.tones, this.breaks);

  final String text;
  final Map<int, int> tones;
  final Set<int> breaks;

  List<Syllable>? parse(int count) {
    return _parseFrom(0, count);
  }

  List<Syllable>? _parseFrom(int start, int count) {
    if (start == text.length) {
      return count == 0 ? const [] : null;
    }
    if (count == 0) {
      return null;
    }
    final match = Syllable._shape.firstMatch(text.substring(start));
    if (match == null) {
      return null;
    }
    final initial = match.group(1) ?? '';
    final longest = match.group(2)!;
    for (var size = longest.length; size > 0; size -= 1) {
      final finale = longest.substring(0, size);
      final shape = Syllable._shape.firstMatch('$initial$finale');
      if (shape == null || shape.group(0) != '$initial$finale') {
        continue;
      }
      final end = start + initial.length + size;
      for (final withR in _erhuaOptions(finale, end)) {
        final stop = withR ? end + 1 : end;
        final syllable = _build(initial, finale, start, stop, withR);
        if (syllable == null) {
          continue;
        }
        final rest = _parseFrom(stop, count - 1);
        if (rest != null) {
          return [syllable, ...rest];
        }
      }
    }
    return null;
  }

  List<bool> _erhuaOptions(String finale, int end) {
    final hasR = finale != 'er' && end < text.length && text[end] == 'r';
    if (!hasR) {
      return const [false];
    }
    return const [false, true];
  }

  Syllable? _build(
    String initial,
    String finale,
    int start,
    int stop,
    bool erhua,
  ) {
    for (var index = start + 1; index < stop; index += 1) {
      if (breaks.contains(index)) {
        return null;
      }
    }
    final marks = [
      for (final entry in tones.entries)
        if (entry.key >= start && entry.key < stop) entry.value,
    ];
    if (marks.length > 1) {
      return null;
    }
    return Syllable(
      initial: initial,
      finale: finale,
      tone: marks.isEmpty ? Syllable.neutralTone : marks.single,
      erhua: erhua,
    );
  }
}
