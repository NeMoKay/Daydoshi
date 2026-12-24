import 'sentence_part.dart';

class Clause {
  Clause(this.parts, {this.listed = const {}}) {
    for (var index = 0; index < parts.length; index += 1) {
      kinds.add(_resolve(index));
    }
  }

  static const List<String> _breaks = [
    '所以',
    '但是',
    '可是',
    '而且',
    '然后',
    '因为',
    '虽然',
    '如果',
    '要是',
  ];
  static const List<String> _alwaysPrepositions = [
    '从',
    '离',
    '向',
    '往',
    '为',
    '为了',
    '除了',
    '关于',
    '被',
    '由',
  ];
  static const List<String> _afterDescribed = [
    '是',
    '很',
    '在',
    '都',
    '也',
    '真',
    '最',
    '非常',
    '太',
  ];
  static const List<String> _surnames = [
    '张',
    '王',
    '李',
    '刘',
    '陈',
    '高',
    '马',
    '白',
    '黄',
    '林',
    '周',
  ];
  static const List<String> _addresses = [
    '阿姨',
    '叔叔',
    '先生',
    '小姐',
    '女士',
    '老师',
    '医生',
    '经理',
    '师傅',
    '校长',
  ];
  static const List<String> _framing = ['是', '有', '没有'];
  static const List<String> _owning = ['有', '没有', '找', '做', '是'];
  static const Map<String, String> _titles = {
    '一下': 'счётное сочетание',
    '一点儿': 'счётное сочетание',
    '一会儿': 'счётное сочетание',
    '第': 'приставка',
    '们': 'суффикс',
    '用': 'глагол',
  };

  final List<SentencePart> parts;
  final Set<int> listed;
  final List<WordKind> kinds = [];

  static List<Clause> split(List<SentencePart> parts) {
    final clauses = <Clause>[];
    var current = <SentencePart>[];
    var listed = <int>{};
    void close() {
      if (current.isNotEmpty) {
        clauses.add(Clause(current, listed: listed));
      }
      current = [];
      listed = {};
    }

    for (final part in parts) {
      if (part.text == '、' && current.isNotEmpty) {
        listed.add(current.length - 1);
        continue;
      }
      if (part.isPunctuation || _breaks.contains(part.text)) {
        close();
      }
      if (!part.isPunctuation) {
        current.add(part);
      }
    }
    close();
    return clauses;
  }

  String partOfSpeech(int index) {
    return _titles[parts[index].text] ?? kinds[index].title;
  }

  bool get showsScene {
    final lasts = parts.indexWhere((part) {
      return part.text == '着';
    });
    return lasts > 0 &&
        kinds.take(lasts).contains(WordKind.place) &&
        !Iterable.generate(lasts).any((index) {
          return kinds[index] == WordKind.preposition ||
              kinds[index] == WordKind.pronoun ||
              kinds[index] == WordKind.adverb;
        });
  }

  late final (int, int)? description = _findDescription();

  (int, int)? _findDescription() {
    for (var mark = 1; mark + 1 < parts.length; mark += 1) {
      if (parts[mark].text != '的') {
        continue;
      }
      final verb = kinds.take(mark).toList().lastIndexOf(WordKind.verb);
      if (verb < 0 || !kinds.skip(mark + 1).contains(WordKind.noun)) {
        continue;
      }
      final moment = parts[mark + 1].text == '时候';
      final after = mark + 2 < parts.length ? parts[mark + 2].text : '';
      final close = verb == mark - 1;
      if (close || moment || _afterDescribed.contains(after)) {
        return (_descriptionStart(verb), mark);
      }
    }
    return _findUnnamed();
  }

  (int, int)? _findUnnamed() {
    final mark = parts.length - 1;
    if (mark < 2 ||
        parts[mark].text != '的' ||
        kinds[mark - 1] != WordKind.verb) {
      return null;
    }
    final start = _descriptionStart(mark - 1);
    if (start == 0 || kinds[start - 1] != WordKind.verb) {
      return null;
    }
    final stressed =
        parts[start - 1].text == '是' && kinds[start] != WordKind.pronoun;
    return stressed ? null : (start, mark);
  }

  int _descriptionStart(int verb) {
    var start = 0;
    var first = verb;
    for (var index = verb - 1; index >= 0; index -= 1) {
      final chained =
          index == first - 1 && !_framing.contains(parts[index].text);
      if (chained && kinds[index] == WordKind.verb) {
        first = index;
        continue;
      }
      final leads = const [
        WordKind.verb,
        WordKind.conjunction,
      ].contains(kinds[index]);
      if (leads) {
        start = index + 1;
        break;
      }
    }
    while (start < verb &&
        const [WordKind.number, WordKind.measure].contains(kinds[start])) {
      start += 1;
    }
    return start;
  }

  bool isInsideDescription(int index) {
    final range = description;
    return range != null && index >= range.$1 && index < range.$2;
  }

  bool isThing(int index) {
    return const [
      WordKind.noun,
      WordKind.pronoun,
      WordKind.name,
    ].contains(kinds[index]);
  }

  WordKind _resolve(int index) {
    final part = parts[index];
    final previous = index == 0 ? null : parts[index - 1];
    final previousKind = index == 0 ? null : kinds[index - 1];
    final next = index + 1 < parts.length ? parts[index + 1] : null;
    final counted =
        previousKind == WordKind.number ||
        (previous != null && '这那哪几每半'.contains(previous.text));
    if (counted && part.isKind(WordKind.measure) && _canCount(part, next)) {
      return WordKind.measure;
    }
    final surname =
        _surnames.contains(part.text) &&
        next != null &&
        _addresses.contains(next.text);
    if (surname) {
      return WordKind.name;
    }
    final uncounted =
        part.kinds.first == WordKind.measure &&
        previousKind == WordKind.noun &&
        part.isKind(WordKind.noun);
    if (uncounted) {
      return WordKind.noun;
    }
    final special = _special(index, part, previous, previousKind, next);
    if (special != null) {
      return special;
    }
    if (part.isKind(WordKind.modal)) {
      return _acts(index + 1) ? WordKind.modal : _fallback(part);
    }
    if (part.isKind(WordKind.place) && part.isKind(WordKind.verb)) {
      final follows = index > 0 && isThing(index - 1);
      return follows || next == null ? WordKind.place : WordKind.verb;
    }
    final beforeVerb = next != null && next.kinds.first == WordKind.verb;
    if (part.isKind(WordKind.verb) && part.isKind(WordKind.adjective)) {
      if (beforeVerb) {
        return WordKind.adjective;
      }
    }
    if (part.isKind(WordKind.noun)) {
      final described =
          previousKind == WordKind.adjective &&
          index > 1 &&
          kinds[index - 2] == WordKind.measure;
      final named =
          described ||
          previousKind == WordKind.measure ||
          previous?.text == '的' ||
          (previous != null && _owning.contains(previous.text));
      if (named && part.kinds.first != WordKind.time) {
        return WordKind.noun;
      }
      final starts = index == 0 || previousKind == WordKind.conjunction;
      final opens = starts && part.kinds.first == WordKind.verb;
      if (opens && next != null && !_continuesVerb(next) && _acts(1)) {
        return WordKind.noun;
      }
    }
    if (part.isKind(WordKind.adjective) && part.isKind(WordKind.adverb)) {
      final beforeModal = next != null && next.kinds.first == WordKind.modal;
      final precedes =
          (beforeVerb || beforeModal) && previousKind != WordKind.measure;
      return precedes ? WordKind.adverb : WordKind.adjective;
    }
    return part.kinds.first;
  }

  WordKind? _special(
    int index,
    SentencePart part,
    SentencePart? previous,
    WordKind? previousKind,
    SentencePart? next,
  ) {
    if (_alwaysPrepositions.contains(part.text)) {
      return next == null ? part.kinds.first : WordKind.preposition;
    }
    switch (part.text) {
      case '夜里':
        return WordKind.time;
      case '就是':
        return next == null ? null : WordKind.verb;
      case '只有':
        return index == 0 ? WordKind.conjunction : WordKind.verb;
      case '好多':
        return next == null || next.text == '了' ? WordKind.adjective : null;
      case '用':
        return _acts(index + 2) ? WordKind.preposition : WordKind.verb;
      case '尽管':
      case '因为':
      case '由于':
        return WordKind.conjunction;
      case '真':
      case '好':
        final stresses = next != null && next.kinds.first == WordKind.adjective;
        return stresses ? WordKind.adverb : null;
      case '把':
      case '比':
        return next == null ? null : WordKind.preposition;
      case '对':
        return next == null || previous?.text == '不' || next.text == '不'
            ? WordKind.adjective
            : WordKind.preposition;
      case '在':
        if (next == null) {
          return WordKind.verb;
        }
        if (next.kinds.first == WordKind.verb) {
          return WordKind.adverb;
        }
        final settles = previousKind == WordKind.verb;
        return settles || _acts(index + 2)
            ? WordKind.preposition
            : WordKind.verb;
      case '给':
        return previousKind == WordKind.verb || _acts(index + 2)
            ? WordKind.preposition
            : WordKind.verb;
      case '到':
        final pairs = parts.take(index).any((other) {
          return other.text == '从';
        });
        return pairs && previousKind != WordKind.verb
            ? WordKind.preposition
            : WordKind.verb;
      case '和':
      case '跟':
        final joins = index > 0 && kinds.contains(WordKind.verb);
        final predicate = _acts(index + 2);
        return predicate && !joins && index > 0
            ? WordKind.preposition
            : WordKind.conjunction;
      case '没有':
        return next != null && next.kinds.first == WordKind.verb
            ? WordKind.adverb
            : WordKind.verb;
      case '还是':
        return kinds.contains(WordKind.verb) && next != null
            ? WordKind.conjunction
            : WordKind.adverb;
      case '那':
        final opens =
            index == 0 && next != null && next.kinds.first != WordKind.verb;
        return opens && next.kinds.first == WordKind.pronoun
            ? WordKind.conjunction
            : WordKind.pronoun;
      case '多':
        return next != null && next.kinds.first == WordKind.verb
            ? WordKind.adverb
            : WordKind.adjective;
      case '半':
        return WordKind.number;
      case '就':
        return WordKind.adverb;
      case '每':
        return WordKind.pronoun;
    }
    return null;
  }

  static bool _canCount(SentencePart part, SentencePart? next) {
    if (part.kinds.first == WordKind.measure || next == null) {
      return true;
    }
    return !const ['的', '了', '在'].contains(next.text);
  }

  static bool _continuesVerb(SentencePart next) {
    return const ['了', '着', '过', '得', '一下'].contains(next.text) ||
        next.kinds.first == WordKind.number ||
        next.kinds.first == WordKind.noun ||
        next.kinds.first == WordKind.pronoun ||
        next.kinds.first == WordKind.verb;
  }

  static WordKind _fallback(SentencePart part) {
    return part.kinds.firstWhere(
      (kind) {
        return kind != WordKind.modal;
      },
      orElse: () {
        return WordKind.modal;
      },
    );
  }

  bool _acts(int from) {
    return parts.skip(from).any((part) {
      return part.kinds.first == WordKind.verb ||
          part.kinds.first == WordKind.adjective ||
          part.kinds.first == WordKind.modal;
    });
  }
}
