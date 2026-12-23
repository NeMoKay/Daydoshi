class Word {
  const Word({
    required this.id,
    required this.hanzi,
    required this.traditional,
    required this.pinyin,
    required this.level,
    required this.gloss,
    required this.exampleChinese,
    required this.examplePinyin,
    required this.exampleTranslation,
  });

  final int id;
  final String hanzi;
  final String traditional;
  final String pinyin;
  final int level;
  final String gloss;
  final String exampleChinese;
  final String examplePinyin;
  final String exampleTranslation;
}
