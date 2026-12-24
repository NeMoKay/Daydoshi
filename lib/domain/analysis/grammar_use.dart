import 'clause.dart';
import 'grammar_pattern.dart';
import 'grammar_point.dart';
import 'grammar_reasons.dart';
import 'sentence_part.dart';
import 'word_role.dart';

class GrammarUse {
  const GrammarUse({
    required this.fragment,
    required this.reason,
    required this.otherwise,
    required this.parts,
  });

  static final RegExp _slot = RegExp(r'\{(\w)\|([^}]*)\}');

  static const Map<String, String> _short = {'change': '了'};
  static const Set<String> _unfinished = {
    RoleTitles.attribute,
    RoleTitles.attributeMark,
    RoleTitles.measure,
    RoleTitles.degree,
    RoleTitles.negation,
    RoleTitles.governed,
  };

  final String fragment;
  final String reason;
  final String otherwise;
  final List<SentencePart> parts;

  bool uses(SentencePart part) {
    return parts.any((used) {
      return identical(used, part);
    });
  }

  static GrammarUse of(
    GrammarPoint point,
    List<SentencePart> parts,
    String description,
  ) {
    final pattern = point.patternIn(description)!;
    final roles = _rolesOf(parts);
    final places = [
      for (final place in pattern.findAll(description))
        _wordsAt(place, parts, roles),
    ];
    final found = places.first;
    final reason = grammarReasons[point.id]!;
    final words = _WordPicker(parts, found);
    return GrammarUse(
      fragment: _short[point.id] ?? _fragmentOf(pattern, found),
      reason: _fill(reason.here, words),
      otherwise: _fill(reason.otherwise, words),
      parts: [for (final place in places) ..._partsOf(point, pattern, place)],
    );
  }

  static List<SentencePart> _wordsAt(
    (int, int) place,
    List<SentencePart> parts,
    Map<SentencePart, String> roles,
  ) {
    final (start, end) = place;
    var last = end;
    while (last < parts.length &&
        last > start &&
        !parts[last].isPunctuation &&
        _continues(roles, parts.sublist(start, last), parts[last])) {
      last += 1;
    }
    return parts.sublist(start, last).where((part) {
      return !part.isPunctuation;
    }).toList();
  }

  static List<SentencePart> _partsOf(
    GrammarPoint point,
    GrammarPattern pattern,
    List<SentencePart> found,
  ) {
    final short = _short[point.id];
    if (short != null) {
      return found.where((part) {
        return part.text == short;
      }).toList();
    }
    if (pattern.isOpen) {
      return [found.first];
    }
    if (pattern.isLong && found.length > 2) {
      return [found.first, found.last];
    }
    return found;
  }

  static bool _continues(
    Map<SentencePart, String> roles,
    List<SentencePart> found,
    SentencePart next,
  ) {
    final last = found.last;
    final role = roles[last];
    if (role == RoleTitles.governed && !last.isKind(WordKind.preposition)) {
      final introduced = found.any((part) {
        return part.isKind(WordKind.preposition);
      });
      return introduced && next.kinds.first == WordKind.verb;
    }
    return _unfinished.contains(role);
  }

  static Map<SentencePart, String> _rolesOf(List<SentencePart> parts) {
    final roles = Map<SentencePart, String>.identity();
    for (final clause in Clause.split(parts)) {
      for (var index = 0; index < clause.parts.length; index += 1) {
        final preposition = clause.kinds[index] == WordKind.preposition;
        roles[clause.parts[index]] = preposition
            ? RoleTitles.governed
            : WordRole.of(clause, index).title;
      }
    }
    return roles;
  }

  static String _fragmentOf(GrammarPattern pattern, List<SentencePart> found) {
    if (pattern.isOpen) {
      return found.first.text;
    }
    if (pattern.isLong && found.length > 2) {
      return '${found.first.text} … ${found.last.text}';
    }
    return found.map((part) {
      return part.text;
    }).join();
  }

  static String _fill(String text, _WordPicker words) {
    final filled = text.replaceAllMapped(_slot, (match) {
      return words.pick(match.group(1)!) ?? match.group(2)!;
    });
    return filled.replaceAll(RegExp(' +'), ' ').replaceAllMapped(
      RegExp(r' ([,.:])'),
      (match) {
        return match.group(1)!;
      },
    );
  }
}

class _WordPicker {
  _WordPicker(List<SentencePart> parts, this._found) {
    for (final clause in Clause.split(parts)) {
      for (var index = 0; index < clause.parts.length; index += 1) {
        _kinds[clause.parts[index]] = clause.kinds[index];
      }
    }
  }

  static const Map<String, String> _modalSenses = {
    '会': 'умение или вероятность',
    '能': 'возможность',
    '能够': 'возможность',
    '可以': 'разрешение или возможность',
    '想': 'желание',
    '要': 'намерение или необходимость',
    '应该': 'совет, «следует»',
    '该': '«пора, следует»',
    '必须': 'строгая необходимость',
    '得': 'необходимость',
    '愿意': 'готовность',
    '敢': 'смелость',
    '打算': 'план',
    '需要': 'необходимость',
    '可能': 'вероятность',
  };
  static const List<WordKind> _things = [
    WordKind.noun,
    WordKind.pronoun,
    WordKind.name,
    WordKind.place,
    WordKind.time,
    WordKind.question,
  ];

  final List<SentencePart> _found;
  final Map<SentencePart, WordKind> _kinds = Map.identity();

  String? pick(String slot) {
    switch (slot) {
      case 'w':
        return _found.first.text;
      case 'v':
        return _first(const [WordKind.verb]);
      case 'd':
        return _secondVerb();
      case 'a':
        return _first(const [WordKind.adjective]);
      case 'c':
        return _first(const [WordKind.measure]);
      case 'm':
        final modal = _first(const [WordKind.modal]);
        final sense = _modalSenses[modal];
        return sense == null ? modal : '$modal, $sense';
      case 'h':
        return _head();
    }
    return _group();
  }

  String? _first(List<WordKind> kinds) {
    for (final part in _found) {
      if (kinds.contains(_kinds[part])) {
        return part.text;
      }
    }
    return null;
  }

  String? _secondVerb() {
    final verbs = _found.where((part) {
      return _kinds[part] == WordKind.verb;
    });
    return verbs.length < 2 ? null : verbs.elementAt(1).text;
  }

  String? _head() {
    final described = _found.any((part) {
      return part.text == '的';
    });
    if (described && _kinds[_found.first] != WordKind.verb) {
      final counts = _found.any((part) {
        return _kinds[part] == WordKind.measure;
      });
      if (counts) {
        return null;
      }
    }
    for (final part in _found.reversed) {
      if (_kinds[part] == WordKind.noun) {
        return part.text;
      }
    }
    return null;
  }

  String? _group() {
    final buffer = StringBuffer();
    var named = false;
    for (final part in _found.skip(1)) {
      final kind = _kinds[part];
      final thing = _things.contains(kind);
      final joins =
          thing ||
          kind == WordKind.number ||
          kind == WordKind.measure ||
          kind == WordKind.affix ||
          (named && part.text == '的') ||
          (!named && kind == WordKind.adjective);
      if (!joins) {
        break;
      }
      named = named || thing;
      buffer.write(part.text);
    }
    return named ? buffer.toString() : null;
  }
}
