class DictionaryEntry {
  const DictionaryEntry({
    required this.id,
    required this.simplified,
    required this.traditional,
    required this.pinyin,
    required this.senses,
    required this.level,
  });

  final int id;
  final String simplified;
  final String traditional;
  final String pinyin;
  final List<String> senses;
  final int? level;

  String get summary {
    return senses.take(2).join('; ');
  }
}
