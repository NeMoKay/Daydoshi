import '../word.dart';
import 'sentence_part.dart';

class Readings {
  const Readings(this._words);

  static const List<String> _affected = ['很', '太', '不太', '真', '更', '最'];
  static const List<String> _receivers = [
    '给',
    '他',
    '她',
    '你',
    '我',
    '书',
    '钱',
    '了',
  ];

  final Map<String, List<Word>> _words;

  Word? choose(String hanzi, SentencePart? previous, String next) {
    final options = _words[hanzi];
    if (options == null) {
      return null;
    }
    if (options.length == 1) {
      return options.first;
    }
    final wanted = _pinyinOf(hanzi, previous, next);
    for (final option in options) {
      if (option.pinyin == wanted || option.gloss.startsWith(wanted)) {
        return option;
      }
    }
    return options.first;
  }

  bool _isKind(String hanzi, List<WordKind> kinds) {
    final options = _words[hanzi] ?? const [];
    return options.any((word) {
      return WordKind.parse(word.kinds).any(kinds.contains);
    });
  }

  bool _isAction(SentencePart? part) {
    if (part == null) {
      return false;
    }
    if (part.isKind(WordKind.verb) || part.isKind(WordKind.adjective)) {
      return true;
    }
    return part.isKind(WordKind.unknown);
  }

  bool _isCounted(SentencePart? part) {
    if (part == null) {
      return false;
    }
    const pointers = ['这', '那', '哪', '每', '各', '几', '两'];
    return part.isKind(WordKind.number) || pointers.contains(part.text);
  }

  String _pinyinOf(String hanzi, SentencePart? previous, String next) {
    final before = previous?.text ?? '';
    switch (hanzi) {
      case '得':
        if (_isAction(previous)) {
          return 'de';
        }
        const quantities = [WordKind.number, WordKind.measure];
        return next == '了' || _isKind(next, quantities) ? 'dé' : 'děi';
      case '地':
        final describes =
            previous != null &&
            !previous.isPunctuation &&
            _isKind(next, const [WordKind.verb]);
        return describes ? 'de' : 'dì';
      case '着':
        final catches = const ['凉', '火', '急'].contains(next);
        return catches || before == '睡' || before == '不' ? 'zháo' : 'zhe';
      case '过':
        final afterVerb =
            previous != null && previous.kinds.first == WordKind.verb;
        return afterVerb ? 'guo' : 'guò';
      case '还':
        return _receivers.contains(next) ? 'huán' : 'hái';
      case '会':
        return _isCounted(previous) || before == '开' ? 'собрание' : 'уметь';
      case '只':
        return _isCounted(previous) ? 'zhī' : 'zhǐ';
      case '长':
        return const ['大', '高', '得', '什么'].contains(next) ? 'zhǎng' : 'cháng';
      case '种':
        return _isCounted(previous) ? 'zhǒng' : 'zhòng';
      case '空':
        return const ['有', '没有', '没'].contains(before) ? 'kòng' : 'kōng';
      case '干':
        final dries = const ['衣服', '头发', '地', '毛巾', '嘴'].contains(before);
        return dries || _affected.contains(before) ? 'gān' : 'gàn';
      case '重':
        return _isKind(next, const [WordKind.verb]) ? 'chóng' : 'zhòng';
      case '为':
        return const ['分', '称', '选', '成'].contains(before) ? 'wéi' : 'wèi';
      case '啊':
        return previous == null || previous.isPunctuation ? 'ā' : 'a';
      case '点':
        return _isCounted(previous) ? 'час' : 'заказывать';
      case '花':
        return const ['钱', '了', '时间', '光'].contains(next)
            ? 'тратить'
            : 'цветок';
      case '站':
        return const ['在', '着', '起来', '了'].contains(next)
            ? 'стоять'
            : 'станция';
      case '等':
        final closes = next.isEmpty || !_isKind(next, WordKind.values);
        return closes && previous != null && previous.isKind(WordKind.noun)
            ? 'и так далее'
            : 'ждать';
      case '两':
        return 'два';
      case '生':
        return 'рожать';
    }
    return '';
  }
}
