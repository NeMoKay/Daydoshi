import 'syllable.dart';

class TypedPinyin {
  const TypedPinyin._();

  static const Map<String, String> _lookalikes = {
    'ă': 'ǎ',
    'ĕ': 'ě',
    'ĭ': 'ǐ',
    'ŏ': 'ǒ',
    'ŭ': 'ǔ',
    'ɑ': 'a',
    'ɡ': 'g',
    "'": '’',
    'ʼ': '’',
    '‘': '’',
    '`': '’',
    'v': 'ü',
  };
  static const Map<String, int> _combined = {
    '\u0304': 1,
    '\u0301': 2,
    '\u030c': 3,
    '\u0306': 3,
    '\u0300': 4,
  };
  static final RegExp _combinedVowel = RegExp(
    '([aeiouü])([\u0304\u0301\u030c\u0306\u0300])',
  );
  static final RegExp _numbered = RegExp('([a-zü]+)([0-5])');
  static final RegExp _numberedOnly = RegExp(
    r'^(?:[a-zü]+[0-5](?:[\s’·-]|//)*)+$',
  );
  static final RegExp _allowed = RegExp(
    r'^[a-züāáǎàōóǒòēéěèīíǐìūúǔùǖǘǚǜńňǹ\s’·-]+$',
  );
  static final RegExp _toned = RegExp('[āáǎàōóǒòēéěèīíǐìūúǔùǖǘǚǜńňǹ]');
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _edges = RegExp(r'^[\s’·-]+|[\s’·-]+$');
  static const int _longestSyllable = 8;

  static bool hasTones(String text) {
    return _toned.hasMatch(text.toLowerCase());
  }

  static String? read(String text, String hanzi) {
    final typed = text.trim().split(RegExp('[/,;](?!/)(?<!//)')).first.trim();
    final reading = _marked(_composed(typed.toLowerCase()))
        ?.replaceAll(_edges, '');
    if (reading == null ||
        reading.length > hanzi.length * _longestSyllable ||
        !_allowed.hasMatch(reading)) {
      return null;
    }
    final syllables = Syllable.split(reading, count: hanzi.length);
    final tails = syllables.where((syllable) => syllable.erhua).length;
    if (syllables.length + tails != hanzi.length) {
      return null;
    }
    final first = typed[0];
    final isName = first != first.toLowerCase() && !_isShouting(typed, reading);
    return isName ? _capitalized(reading) : reading;
  }

  static bool _isShouting(String typed, String reading) {
    return reading.length > 1 && typed == typed.toUpperCase();
  }

  static String _capitalized(String reading) {
    return '${reading[0].toUpperCase()}${reading.substring(1)}';
  }

  static String _composed(String text) {
    var result = text
        .replaceAll('u:', 'ü')
        .replaceAll('u\u0308', 'ü')
        .replaceAllMapped(_combinedVowel, (match) {
          return Syllable.marked(match.group(1)!, _combined[match.group(2)]!);
        });
    for (final entry in _lookalikes.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result.replaceAll(RegExp(r'\s+'), ' ');
  }

  static String? _marked(String text) {
    if (!text.contains(RegExp('[0-9]'))) {
      return text.replaceAll('//', '');
    }
    if (!_numberedOnly.hasMatch(text)) {
      return null;
    }
    final result = StringBuffer();
    var end = 0;
    for (final match in _numbered.allMatches(text)) {
      final between = text.substring(end, match.start).replaceAll('//', '');
      final letters = match.group(1)!;
      final tone = int.parse(match.group(2)!);
      end = match.end;
      if (letters == 'r') {
        result.write('r');
        continue;
      }
      final syllables = Syllable.split(letters, count: 1);
      if (syllables.length != 1) {
        return null;
      }
      final syllable = syllables.single.copyWith(
        tone: tone == 0 ? Syllable.neutralTone : tone,
      );
      result.write(between);
      if (between.isEmpty && result.isNotEmpty && _opensWithVowel(letters)) {
        result.write('’');
      }
      result.write(syllable.text);
    }
    return result.toString();
  }

  static bool _opensWithVowel(String letters) {
    return 'aeo'.contains(letters[0]);
  }

  static String compact(String pinyin) {
    return _composed(pinyin.toLowerCase())
        .split('')
        .where(_letter.hasMatch)
        .join();
  }
}
