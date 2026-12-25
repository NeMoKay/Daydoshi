import '../spoken_phrase.dart';
import '../word_example.dart';

class SpeakingExercise {
  const SpeakingExercise({required this.example, required this.phrase});

  static const int fewestSigns = 3;
  static const int mostSigns = 14;

  final WordExample example;
  final SpokenPhrase phrase;

  static SpeakingExercise? of(WordExample example) {
    final phrase = SpokenPhrase.read(example.chinese, example.pinyin);
    if (phrase == null) {
      return null;
    }
    final size = phrase.signs.length;
    if (size < fewestSigns || size > mostSigns) {
      return null;
    }
    return SpeakingExercise(example: example, phrase: phrase);
  }
}
