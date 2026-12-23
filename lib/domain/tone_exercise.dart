import 'syllable.dart';
import 'word.dart';

class ToneExercise {
  ToneExercise({required this.syllables, required this.spoken});

  factory ToneExercise.of(Word word) {
    final syllables = Syllable.split(
      word.pinyin,
      count: word.characters.length,
    );
    return ToneExercise(
      syllables: syllables,
      spoken: Syllable.spoken(word.hanzi, syllables),
    );
  }

  static const List<int> tones = [1, 2, 3, 4, Syllable.neutralTone];

  final List<Syllable> syllables;
  final List<Syllable> spoken;
  final List<int> _chosen = [];

  static bool isPossible(Word word) {
    final syllables = ToneExercise.of(word).syllables;
    if (!word.isOwn) {
      return syllables.isNotEmpty;
    }
    return syllables.any((syllable) {
      return syllable.tone != Syllable.neutralTone;
    });
  }

  int get index {
    return _chosen.length;
  }

  bool get isComplete {
    return _chosen.length == syllables.length;
  }

  bool get changesInSpeech {
    for (var position = 0; position < syllables.length; position += 1) {
      if (syllables[position].tone != spoken[position].tone) {
        return true;
      }
    }
    return false;
  }

  int get mistakes {
    var count = 0;
    for (var position = 0; position < _chosen.length; position += 1) {
      if (!isRight(position)) {
        count += 1;
      }
    }
    return count;
  }

  int? chosenAt(int position) {
    if (position >= _chosen.length) {
      return null;
    }
    return _chosen[position];
  }

  bool isRight(int position) {
    final tone = chosenAt(position);
    return tone == syllables[position].tone || tone == spoken[position].tone;
  }

  void choose(int tone) {
    if (!isComplete) {
      _chosen.add(tone);
    }
  }

  void returnTo(int position) {
    if (isComplete || position < 0 || position >= _chosen.length) {
      return;
    }
    _chosen.removeRange(position, _chosen.length);
  }
}
