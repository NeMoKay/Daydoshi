import 'word.dart';

class WordList {
  const WordList({
    required this.id,
    required this.title,
    required this.level,
    required this.words,
  });

  final String id;
  final String title;
  final int level;
  final List<Word> words;

  bool get isOwn {
    return level == Word.ownLevel;
  }

  bool contains(Word word) {
    return words.any((other) {
      return other.id == word.id;
    });
  }
}
