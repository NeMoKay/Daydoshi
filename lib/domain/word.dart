class Word {
  const Word({
    required this.id,
    required this.hanzi,
    required this.traditional,
    required this.pinyin,
    required this.level,
    required this.gloss,
    this.exampleChinese = '',
    this.examplePinyin = '',
    this.exampleTranslation = '',
    this.kinds = '',
  });

  static const int ownLevel = 0;
  static const int collectionLevel = 9;
  static const int _lastOfficialId = 20000;
  static const int _firstOwnId = 1000000;
  static const int _ownIdRange = 0x1000000000000;

  static final RegExp _chinese = RegExp(r'[\u3400-\u9fff]');
  static final RegExp _senseBreak = RegExp('[;,()]');

  final int id;
  final String hanzi;
  final String traditional;
  final String pinyin;
  final int level;
  final String gloss;
  final String exampleChinese;
  final String examplePinyin;
  final String exampleTranslation;
  final String kinds;

  bool get isOwn {
    return level == ownLevel;
  }

  bool get isAddition {
    return !isOwn && id > _lastOfficialId;
  }

  bool get isFromCollection {
    return level == collectionLevel;
  }

  static String levelName(int level) {
    switch (level) {
      case ownLevel:
        return 'словарь';
      case collectionLevel:
        return 'коллекция';
      default:
        return 'HSK $level';
    }
  }

  bool get hasExample {
    return exampleChinese.isNotEmpty;
  }

  List<String> get characters {
    return [for (final match in _chinese.allMatches(hanzi)) match.group(0)!];
  }

  Set<String> get _senses {
    return {
      for (final sense in gloss.toLowerCase().split(_senseBreak))
        if (sense.trim().isNotEmpty) sense.trim(),
    };
  }

  bool sharesSenseWith(Word other) {
    return other._senses.any(_senses.contains);
  }

  static int ownIdFor(String hanzi, String pinyin) {
    var hash = 7;
    for (final unit in '$hanzi|$pinyin'.codeUnits) {
      hash = (hash * 31 + unit) % _ownIdRange;
    }
    return _firstOwnId + hash;
  }
}
