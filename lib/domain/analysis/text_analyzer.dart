import '../dictionary_entry.dart';
import '../syllable.dart';
import '../word.dart';
import 'chinese_number.dart';
import 'readings.dart';
import 'sentence_part.dart';

class TextAnalyzer {
  TextAnalyzer({required Iterable<Word> words, required this._findEntry}) {
    for (final word in words) {
      _words
          .putIfAbsent(word.hanzi, () {
            return [];
          })
          .add(word);
    }
    _readings = Readings(_words);
  }

  static const int _longest = 8;
  static const double _signCost = 1.1;
  static const double _wordCost = 1;
  static const double _levelCost = 0.02;
  static const int _extraLevel = 3;
  static const double _entryCost = 1.3;
  static const double _longEntryCost = 2.3;
  static const double _strangerCost = 1.8;
  static const double _numberCost = 0.9;

  static const Map<String, String> _names = {
    '小明': 'Xiǎomíng',
    '小红': 'Xiǎohóng',
    '小王': 'Xiǎo Wáng',
    '小李': 'Xiǎo Lǐ',
    '小美': 'Xiǎoměi',
  };

  static const String _connecting =
      '的了吗呢吧着过我你他她它们是有在和不没很也都就这那个一几给把被让从到对说要会能想'
      '又再还太最去来看吃喝买做种';

  static const String _toppling = '吹摔推打跌累病撞';
  static const String _outcomes = '完到满懂错';
  static const String _counts = '一二三四五六七八九十两几第';
  static const String _counted = '一二三四五六七八九十次个天年月日周步块元岁名位本只条件张杯瓶家点分号层楼倍种';

  static const Set<String> _accidental = {
    '多事',
    '国人',
    '多大',
    '换新',
    '年前',
    '学好',
    '走错',
    '考完',
    '累坏',
    '两倍',
    '人多',
    '盆花',
    '年中',
    '连坐',
    '家小',
    '分钱',
    '下腰',
  };

  static const Set<String> _phrases = {
    '买东西',
    '在家',
    '多少钱',
    '吃饭',
    '吃药',
    '看书',
    '看电影',
    '看手机',
    '听歌',
    '打球',
    '打篮球',
    '踢足球',
    '洗衣服',
    '洗手',
    '洗碗',
    '洗脸',
    '刷牙',
    '开门',
    '敲门',
    '摇头',
    '付钱',
    '找钱',
    '取钱',
    '存钱',
    '想家',
    '有空儿',
    '交朋友',
    '找工作',
    '牙疼',
    '肚子疼',
    '看到',
    '听到',
    '见到',
    '找到',
    '想到',
    '放到',
    '拿到',
    '回到',
    '没想到',
    '送给',
    '交给',
    '喜欢上',
    '有人',
    '不太',
    '是不是',
    '能不能',
    '第一',
    '上个月',
    '下个月',
    '半个小时',
    '一句话',
    '到处都是',
    '开心极了',
    '中国菜',
    '好朋友',
    '老朋友',
    '新客户',
    '老客户',
    '没什么',
    '没用',
    '床上',
    '不停',
  };
  static const double _phraseCost = 1.25;

  static const String _pointing = '每这那哪几两多';

  static const Map<(String, String), List<String>> _misread = {
    ('交费', '用'): ['交', '费用'],
    ('东', '北边'): ['东北', '边'],
    ('在线', '上学'): ['在', '线上', '学'],
    ('慢', '慢走'): ['慢慢', '走'],
    ('很', '多次'): ['很多', '次'],
    ('很', '多大'): ['很多', '大'],
    ('很', '早就'): ['很', '早', '就'],
    ('存在', '银行'): ['存', '在', '银行'],
  };

  static final RegExp _chinese = RegExp(r'[\u3400-\u9fff]');
  static final RegExp _foreign = RegExp(r'[A-Za-z0-9]');

  final DictionaryEntry? Function(String hanzi) _findEntry;
  final Map<String, List<Word>> _words = {};
  final Map<String, DictionaryEntry?> _entries = {};
  late final Readings _readings;

  List<SentencePart> analyze(String text, {bool usesDictionary = true}) {
    final pieces = _split(text, usesDictionary);
    final parts = <SentencePart>[];
    for (var index = 0; index < pieces.length; index += 1) {
      final previous = parts.isEmpty ? null : parts.last;
      final next = index + 1 < pieces.length ? pieces[index + 1] : '';
      parts.add(_describe(pieces[index], previous, next, usesDictionary));
    }
    return _changeTones(parts);
  }

  List<String> _split(String text, bool usesDictionary) {
    final costs = List<double>.filled(text.length + 1, double.infinity);
    final starts = List<int>.filled(text.length + 1, 0);
    costs[0] = 0;
    for (var start = 0; start < text.length; start += 1) {
      final options = _optionsFrom(text, start, usesDictionary);
      for (final MapEntry(key: end, value: cost) in options.entries) {
        final total = costs[start] + cost;
        if (total < costs[end] - 0.0001) {
          costs[end] = total;
          starts[end] = start;
        }
      }
    }
    final pieces = <String>[];
    var end = text.length;
    while (end > 0) {
      pieces.add(text.substring(starts[end], end));
      end = starts[end];
    }
    return _separate(pieces.reversed.toList());
  }

  Map<int, double> _optionsFrom(String text, int start, bool usesDictionary) {
    final options = <int, double>{start + 1: _strangerCost};
    final foreign = _runLength(text, start, _foreign.hasMatch);
    if (foreign > 0) {
      return {start + foreign: _wordCost};
    }
    final number = _runLength(text, start, ChineseNumber.isSign);
    if (number > 1 && text[start] != '零') {
      options[start + number] = _numberCost;
    }
    for (var size = 1; size <= _longest; size += 1) {
      final end = start + size;
      if (end > text.length || !_chinese.hasMatch(text[end - 1])) {
        break;
      }
      final cost = _costOf(text.substring(start, end), usesDictionary);
      if (cost != null && cost < (options[end] ?? double.infinity)) {
        options[end] = cost;
      }
    }
    return options;
  }

  int _runLength(String text, int start, bool Function(String sign) fits) {
    var end = start;
    while (end < text.length && fits(text[end])) {
      end += 1;
    }
    return end - start;
  }

  double? _costOf(String hanzi, bool usesDictionary) {
    if (_names.containsKey(hanzi)) {
      return _numberCost;
    }
    if (_phrases.contains(hanzi)) {
      return hanzi.length * _phraseCost;
    }
    final words = _words[hanzi];
    if (words != null) {
      if (words.first.isAddition) {
        return _entryCost;
      }
      final base = hanzi.length == 1 ? _signCost : _wordCost;
      final level = words.first.isOwn ? _extraLevel : words.first.level;
      return base + level * _levelCost;
    }
    if (!usesDictionary || hanzi.length == 1) {
      return null;
    }
    if (_isPhrase(hanzi)) {
      return null;
    }
    if (_entryOf(hanzi) == null) {
      return null;
    }
    return hanzi.length > 2 ? _longEntryCost : _entryCost;
  }

  bool _isPhrase(String hanzi) {
    if (_accidental.contains(hanzi) ||
        hanzi.split('').any(_connecting.contains)) {
      return true;
    }
    if (hanzi.length != 2) {
      return false;
    }
    final [first, last] = hanzi.split('');
    if (_counts.contains(first) && _counted.contains(last)) {
      return true;
    }
    final base = _words[first]?.first.kinds ?? '';
    return _outcomes.contains(last) && base.contains(WordKind.verb.code);
  }

  DictionaryEntry? _entryOf(String hanzi) {
    return _entries.putIfAbsent(hanzi, () {
      return _findEntry(hanzi);
    });
  }

  List<String> _separate(List<String> pieces) {
    final conditional = pieces.any(const ['如果', '要是'].contains);
    final result = <String>[];
    for (var index = 0; index < pieces.length; index += 1) {
      final piece = pieces[index];
      final next = index + 1 < pieces.length ? pieces[index + 1] : '';
      if (piece == '的话' && !(conditional && next == '，')) {
        result.addAll(['的', '话']);
      } else if (piece == '很多' && _closes(result, next)) {
        result.addAll(['很', '多']);
      } else if (piece == '个人' && _isCounted(result)) {
        result.addAll(['个', '人']);
      } else if (_misread[(piece, next)] case final correct?) {
        result.addAll(correct);
        index += 1;
      } else {
        result.add(piece);
      }
    }
    return result;
  }

  static bool _closes(List<String> before, String next) {
    final ends = next.isEmpty || !_chinese.hasMatch(next);
    return ends && before.isNotEmpty && before.last != '了';
  }

  static bool _isCounted(List<String> before) {
    if (before.isEmpty) {
      return false;
    }
    final last = before.last;
    return _pointing.contains(last) ||
        last.split('').every(ChineseNumber.isSign);
  }

  SentencePart _describe(
    String text,
    SentencePart? previous,
    String next,
    bool usesDictionary,
  ) {
    final name = _names[text];
    if (name != null) {
      return SentencePart(
        text: text,
        pinyin: name,
        gloss: 'имя',
        kinds: const [WordKind.name],
      );
    }
    final falls = previous != null && _toppling.contains(previous.text);
    if (text == '倒' && falls) {
      return const SentencePart(
        text: '倒',
        pinyin: 'dǎo',
        gloss: 'упасть, свалиться',
        kinds: [WordKind.verb],
      );
    }
    final word = _readings.choose(text, previous, next);
    if (word != null) {
      return SentencePart(
        text: text,
        pinyin: word.pinyin.split('/').first,
        gloss: word.gloss,
        kinds: WordKind.parse(word.kinds),
        word: word,
      );
    }
    if (text.split('').every(ChineseNumber.isSign)) {
      return SentencePart(
        text: text,
        pinyin: _numberPinyin(text),
        gloss: '${ChineseNumber.parse(text)}',
        kinds: const [WordKind.number],
      );
    }
    final entry = usesDictionary && _chinese.hasMatch(text)
        ? _entryOf(text)
        : null;
    if (entry == null) {
      return SentencePart(text: text);
    }
    return SentencePart(
      text: text,
      pinyin: entry.pinyin.split(RegExp('[,;]')).first.trim(),
      gloss: entry.summary,
      kinds: [WordKind.guess(entry.summary)],
    );
  }

  String _numberPinyin(String text) {
    final signs = text.split('');
    final readings = [
      for (final sign in signs) _words[sign]?.first.pinyin ?? '',
    ];
    for (var index = 0; index + 1 < signs.length; index += 1) {
      if (signs[index] == '一' && '百千'.contains(signs[index + 1])) {
        readings[index] = 'yì';
      }
      if (signs[index] == '一' && signs[index + 1] == '万') {
        readings[index] = 'yí';
      }
    }
    final joined = StringBuffer();
    for (final reading in readings) {
      if (joined.isNotEmpty && reading.startsWith('è')) {
        joined.write('’');
      }
      joined.write(reading);
    }
    return joined.toString();
  }

  List<SentencePart> _changeTones(List<SentencePart> parts) {
    final result = <SentencePart>[];
    for (var index = 0; index < parts.length; index += 1) {
      final part = parts[index];
      final previous = index == 0 ? null : parts[index - 1];
      final next = index + 1 < parts.length ? parts[index + 1] : null;
      final tone = _firstTone(next);
      if (part.text == '不' && tone == 4) {
        result.add(part.withPinyin('bú'));
      } else if (part.text == '了' && previous?.text == '不') {
        result.add(part.withPinyin('liǎo'));
      } else if (part.text == '为' && _hasBefore(result, '称')) {
        result.add(part.withPinyin('wéi'));
      } else if (part.text == '当' && _hasBefore(result, '把')) {
        result.add(part.withPinyin('dàng'));
      } else if (part.text == '结' && _hasBefore(result, '树')) {
        result.add(part.withPinyin('jiē'));
      } else if (part.text == '一' &&
          tone != null &&
          !_isPlain(previous, next)) {
        result.add(part.withPinyin(tone == 4 ? 'yí' : 'yì'));
      } else {
        result.add(part);
      }
    }
    return result;
  }

  static bool _hasBefore(List<SentencePart> parts, String text) {
    return parts.any((part) {
      return part.text == text;
    });
  }

  static bool _isPlain(SentencePart? previous, SentencePart? next) {
    final before = previous?.text ?? '';
    final after = next?.text ?? '';
    final isDate = before.endsWith('月') && const ['号', '日'].contains(after);
    return isDate || before == '第' || after == '比';
  }

  int? _firstTone(SentencePart? part) {
    if (part == null || part.pinyin.isEmpty || part.isKind(WordKind.number)) {
      return null;
    }
    final syllables = Syllable.split(part.pinyin, count: part.text.length);
    return syllables.isEmpty ? null : syllables.first.tone;
  }
}
