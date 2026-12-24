import 'dart:math';

import '../analysis/sentence_part.dart';
import '../word_example.dart';

class PhraseTile {
  const PhraseTile({required this.text, this.pinyin = '', this.gloss = ''});

  factory PhraseTile.of(SentencePart part) {
    return PhraseTile(text: part.text, pinyin: part.pinyin, gloss: part.gloss);
  }

  final String text;
  final String pinyin;
  final String gloss;
}

class PhraseExercise {
  PhraseExercise({
    required this.example,
    required this.parts,
    List<PhraseTile> extra = const [],
    Random? random,
  }) : answer = [
         for (final part in parts)
           if (!part.isPunctuation) PhraseTile.of(part),
       ] {
    tiles = [...answer, ...extra];
    final chance = random ?? Random();
    do {
      tiles.shuffle(chance);
    } while (_startsRight && answer.length > 1);
  }

  static const int fewestTiles = 3;
  static const int mostTiles = 9;

  final WordExample example;
  final List<SentencePart> parts;
  final List<PhraseTile> answer;
  late final List<PhraseTile> tiles;
  final List<int> _placed = [];

  static bool fits(List<SentencePart> parts) {
    final words = parts.where((part) {
      return !part.isPunctuation;
    }).toList();
    final breaks = parts.where((part) {
      return part.isPunctuation;
    });
    final distinct = words.map((part) {
      return part.text;
    }).toSet();
    return words.length >= fewestTiles &&
        words.length <= mostTiles &&
        distinct.length > 2 &&
        breaks.length < 3;
  }

  bool get _startsRight {
    return _matches(tiles.take(answer.length).toList());
  }

  List<int> get placed {
    return List.unmodifiable(_placed);
  }

  List<PhraseTile> get placedTiles {
    return [for (final index in _placed) tiles[index]];
  }

  bool isPlaced(int index) {
    return _placed.contains(index);
  }

  bool get isFull {
    return _placed.length == answer.length;
  }

  void place(int index) {
    if (!isPlaced(index) && !isFull) {
      _placed.add(index);
    }
  }

  void takeBack(int index) {
    _placed.remove(index);
  }

  void takeLast() {
    if (_placed.isNotEmpty) {
      _placed.removeLast();
    }
  }

  void move(int from, int to) {
    final index = _placed.removeAt(from);
    _placed.insert(to.clamp(0, _placed.length), index);
  }

  bool get isRight {
    return isFull && _matches(placedTiles);
  }

  int get rightStart {
    var best = 0;
    for (final order in _orders) {
      var count = 0;
      while (count < _placed.length &&
          count < order.length &&
          tiles[_placed[count]].text == order[count]) {
        count += 1;
      }
      best = max(best, count);
    }
    return best;
  }

  bool _matches(List<PhraseTile> attempt) {
    return _orders.any((order) {
      if (order.length != attempt.length) {
        return false;
      }
      for (var index = 0; index < order.length; index += 1) {
        if (order[index] != attempt[index].text) {
          return false;
        }
      }
      return true;
    });
  }

  late final List<List<String>> _orders = PhraseOrder.waysOf(parts);
}

class PhraseOrder {
  const PhraseOrder._();

  static const Set<WordKind> _subjects = {
    WordKind.pronoun,
    WordKind.noun,
    WordKind.name,
  };

  static List<List<String>> waysOf(List<SentencePart> parts) {
    final words = parts.where((part) {
      return !part.isPunctuation;
    }).toList();
    final texts = [for (final word in words) word.text];
    final moved = _withMovedTime(parts, texts);
    return [texts, ?moved];
  }

  static bool _isTime(SentencePart part) {
    return part.kinds.first == WordKind.time;
  }

  static bool _isSubject(SentencePart part) {
    return _subjects.contains(part.kinds.first);
  }

  static List<String>? _withMovedTime(
    List<SentencePart> parts,
    List<String> texts,
  ) {
    var end = 0;
    while (end < parts.length && _isTime(parts[end])) {
      end += 1;
    }
    if (end > 0) {
      final next = end < parts.length ? parts[end] : null;
      final after = end + 1 < parts.length ? parts[end + 1] : null;
      final alone =
          next != null &&
          _isSubject(next) &&
          (after == null || (after.text != '的' && !_isSubject(after)));
      if (!alone) {
        return null;
      }
      return [next.text, ...texts.take(end), ...texts.skip(end + 1)];
    }
    if (parts.length < 3 || !_isSubject(parts.first)) {
      return null;
    }
    var last = 1;
    while (last < parts.length && _isTime(parts[last])) {
      last += 1;
    }
    if (last == 1) {
      return null;
    }
    return [...texts.sublist(1, last), texts.first, ...texts.skip(last)];
  }
}
