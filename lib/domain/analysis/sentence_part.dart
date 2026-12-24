import '../word.dart';

enum WordKind {
  time('t', 'слово времени'),
  place('l', 'слово места'),
  modal('m', 'модальный глагол'),
  question('q', 'вопросительное слово'),
  pronoun('r', 'местоимение'),
  name('e', 'имя собственное'),
  noun('n', 'существительное'),
  verb('v', 'глагол'),
  adjective('a', 'прилагательное'),
  adverb('d', 'наречие'),
  number('u', 'числительное'),
  measure('c', 'счётное слово'),
  preposition('p', 'предлог'),
  conjunction('j', 'союз'),
  particle('x', 'частица'),
  interjection('i', 'восклицание'),
  affix('k', 'часть слова'),
  unknown('z', 'слово из словаря');

  const WordKind(this.code, this.title);

  final String code;
  final String title;

  static final RegExp _action = RegExp(
    r'(?:[аеиоуыя]ть(?:ся)?|сти(?:сь)?|чь(?:ся)?|йти)$',
  );
  static final RegExp _quality = RegExp(r'(?:ый|ий|ой)$');
  static const Set<String> _things = {
    'мать',
    'кровать',
    'сеть',
    'путь',
    'печать',
    'память',
    'ночь',
    'речь',
    'дочь',
    'печь',
    'помощь',
  };

  static WordKind guess(String gloss) {
    final sense = gloss.split(RegExp('[;,(]')).first;
    final words = sense.split(' ').where((word) {
      return word.isNotEmpty && !word.endsWith('.') && !word.endsWith(':');
    });
    if (words.isEmpty) {
      return unknown;
    }
    final word = words.first.toLowerCase();
    if (_things.contains(word)) {
      return noun;
    }
    if (_action.hasMatch(word)) {
      return verb;
    }
    return _quality.hasMatch(word) ? adjective : noun;
  }

  static List<WordKind> parse(String codes) {
    final kinds = [
      for (final code in codes.split(''))
        for (final kind in values)
          if (kind.code == code) kind,
    ];
    if (kinds.isEmpty) {
      return const [unknown];
    }
    return kinds;
  }
}

class SentencePart {
  const SentencePart({
    required this.text,
    this.pinyin = '',
    this.gloss = '',
    this.kinds = const [WordKind.unknown],
    this.word,
  });

  static final RegExp _letters = RegExp(r'[\u3400-\u9fffA-Za-z0-9]');

  final String text;
  final String pinyin;
  final String gloss;
  final List<WordKind> kinds;
  final Word? word;

  bool get isPunctuation {
    return !_letters.hasMatch(text);
  }

  bool isKind(WordKind kind) {
    return kinds.contains(kind);
  }

  SentencePart withPinyin(String value) {
    return SentencePart(
      text: text,
      pinyin: value,
      gloss: gloss,
      kinds: kinds,
      word: word,
    );
  }
}
