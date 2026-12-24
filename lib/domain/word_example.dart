class WordExample {
  const WordExample({
    required this.wordId,
    required this.chinese,
    required this.pinyin,
    required this.translation,
    required this.parts,
    this.storyLine = '',
  });

  final int wordId;
  final String chinese;
  final String pinyin;
  final String translation;
  final List<String> parts;
  final String storyLine;
}
