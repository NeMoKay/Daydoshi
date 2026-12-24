class DictionaryEntry {
  const DictionaryEntry({
    required this.id,
    required this.simplified,
    required this.traditional,
    required this.pinyin,
    required this.senses,
    required this.level,
  });

  static const int _shortCount = 2;

  final int id;
  final String simplified;
  final String traditional;
  final String pinyin;
  final List<String> senses;
  final int? level;

  static Set<String> _meaningsOf(String sense) {
    if (sense.contains('(')) {
      return {sense.trim().toLowerCase()};
    }
    return {
      for (final meaning in sense.split(RegExp('[,;]')))
        meaning.trim().toLowerCase(),
    };
  }

  List<String> get distinctSenses {
    final meanings = senses.map(_meaningsOf).toList();
    return [
      for (var index = 0; index < senses.length; index += 1)
        if (!_isRepeated(meanings, index)) senses[index],
    ];
  }

  static bool _isRepeated(List<Set<String>> meanings, int index) {
    for (var other = 0; other < meanings.length; other += 1) {
      if (other == index || !meanings[other].containsAll(meanings[index])) {
        continue;
      }
      final isSame = meanings[other].length == meanings[index].length;
      if (!isSame || other < index) {
        return true;
      }
    }
    return false;
  }

  String get summary {
    return distinctSenses.take(_shortCount).join('; ');
  }
}
