import 'clause.dart';
import 'sentence_part.dart';
import 'word_role.dart';

class OrderStep {
  OrderStep(this.title, this.text);

  final String title;
  String text;
}

class WordOrder {
  const WordOrder({required this.steps, required this.reasons});

  static const int reasonLimit = 5;
  static const int enoughReasons = 2;

  final List<OrderStep> steps;
  final List<String> reasons;

  static WordOrder of(List<SentencePart> parts) {
    final asks = parts.any((part) {
      return part.text == '？' || part.text == '?';
    });
    final readers = Clause.split(parts).map((clause) {
      return _ClauseReader(clause, asks: asks);
    }).toList();
    final reasons = <String>[];
    for (final reader in readers) {
      _collect(reader.linkReasons(), reasons);
    }
    for (final reader in readers) {
      _collect(reader.reasons(), reasons);
    }
    if (reasons.length < enoughReasons) {
      for (final reader in readers) {
        _collect(reader.commonReasons(), reasons);
      }
    }
    return WordOrder(
      steps: [for (final reader in readers) ...reader.steps()],
      reasons: reasons.take(reasonLimit).map((reason) {
        return '$reason.';
      }).toList(),
    );
  }

  static void _collect(List<String> found, List<String> reasons) {
    for (final reason in found) {
      final topic = reason.split(':').last;
      final repeated = reasons.any((other) {
        return other.endsWith(topic);
      });
      if (!repeated) {
        reasons.add(reason);
      }
    }
  }
}

class _ClauseReader {
  _ClauseReader(this._clause, {required this._asks})
    : _roles = [
        for (var index = 0; index < _clause.parts.length; index += 1)
          WordRole.of(_clause, index),
      ];

  static const Map<String, String> _groups = {
    '在': 'где',
    '从': 'откуда',
    '到': 'докуда',
    '给': 'кому',
    '对': 'к кому, к чему',
    '跟': 'с кем',
    '和': 'с кем',
    '比': 'по сравнению с кем или с чем',
    '把': 'с чем это сделали',
    '被': 'кем',
    '离': 'от чего',
    '向': 'куда, к кому',
    '往': 'куда',
    '为': 'для кого',
    '为了': 'ради чего',
    '除了': 'кроме чего',
    '关于': 'о чём',
    '由': 'кем',
    '用': 'чем',
  };

  static const String _wishes = 'можно, нужно, хочется';
  static const List<String> _joined = ['как вышло', 'когда', _wishes];
  static const Map<String, String> _links = {
    '因为': 'сначала причина, потом что из неё вышло',
    '虽然': 'сначала то, что мешает, потом главное',
    '尽管': 'сначала то, что мешает, потом главное',
    '如果': 'сначала условие, потом что из него следует',
    '要是': 'сначала условие, потом что из него следует',
    '只要': 'сначала условие, потом что из него следует',
    '只有': 'сначала условие, потом что из него следует',
    '为了': 'сначала цель, потом что ради неё делают',
    '不但': 'сначала первое, потом то, что ещё сильнее',
    '一边': 'оба действия стоят рядом, каждое со своим 一边',
  };

  final Clause _clause;
  final List<WordRole> _roles;
  final bool _asks;

  List<SentencePart> get _parts {
    return _clause.parts;
  }

  bool _follows(int index) {
    final title = _roles[index].title;
    return const [
          RoleTitles.finished,
          RoleTitles.lasting,
          RoleTitles.experience,
          RoleTitles.plural,
          RoleTitles.repeated,
        ].contains(title) ||
        _linksRepeat(index);
  }

  bool _linksRepeat(int index) {
    return index + 1 < _parts.length &&
        const ['一', '不', '没', '了'].contains(_parts[index].text) &&
        _roles[index + 1].title == RoleTitles.repeated;
  }

  bool _closesPhrase(int index) {
    return _roles[index].title == RoleTitles.attributeMark &&
        (index + 1 == _parts.length ||
            _clause.kinds[index + 1] == WordKind.particle);
  }

  bool _leads(int index) {
    final title = _roles[index].title;
    if (_closesPhrase(index)) {
      return false;
    }
    return const [
          RoleTitles.attribute,
          RoleTitles.attributeMark,
          RoleTitles.measure,
          RoleTitles.ordinal,
          RoleTitles.negation,
          RoleTitles.degree,
          RoleTitles.manner,
        ].contains(title) ||
        _clause.isInsideDescription(index);
  }

  String _titleOf(int index) {
    final title = _roles[index].title;
    final kind = _clause.kinds[index];
    switch (title) {
      case RoleTitles.subject:
        return kind == WordKind.place ? 'где' : 'кто или что';
      case RoleTitles.topic:
        return 'о чём речь';
      case RoleTitles.time:
        return 'когда';
      case RoleTitles.place:
        return _isGoal(index) ? 'куда' : 'где';
      case RoleTitles.modal:
        return _wishes;
      case RoleTitles.predicate:
      case RoleTitles.mainPredicate:
        if (kind == WordKind.adjective) {
          return 'какой';
        }
        if (const ['有', '没有', '只有'].contains(_parts[index].text)) {
          return 'есть или нет';
        }
        return kind == WordKind.verb ? 'что делает' : 'что с ним';
      case RoleTitles.link:
        return 'это';
      case RoleTitles.frame:
        return 'именно';
      case RoleTitles.linked:
        return 'кто это, что это';
      case RoleTitles.secondPredicate:
        return _isAsked(index) ? 'что сделает' : 'что делает ещё';
      case RoleTitles.goal:
        return 'зачем';
      case RoleTitles.object:
        return 'что';
      case RoleTitles.result:
      case RoleTitles.possibility:
        return 'чем кончилось';
      case RoleTitles.direction:
        return 'в какую сторону';
      case RoleTitles.estimate:
      case RoleTitles.estimateMark:
        return 'как вышло';
      case RoleTitles.quantity:
      case RoleTitles.count:
      case RoleTitles.unit:
        return 'сколько';
      case RoleTitles.phraseParticle:
        return 'оттенок';
      case RoleTitles.conjunction:
        return 'связка';
      case RoleTitles.pivot:
        return 'кого просят';
      case RoleTitles.politeness:
        return 'просьба';
      case RoleTitles.attributeMark:
        final done = index > 0 && _clause.kinds[index - 1] == WordKind.verb;
        if (done) {
          return 'что сделали';
        }
        return _verbBefore(index) == null ? 'какой' : 'что';
      case RoleTitles.mannerMark:
        return 'как';
      case RoleTitles.standalone:
        return 'реплика';
    }
    return kind == WordKind.question ? 'как, почему' : 'уточнение';
  }

  List<OrderStep> steps() {
    final steps = <OrderStep>[];
    var pending = '';
    var glued = false;
    var index = 0;
    while (index < _parts.length) {
      final text = _parts[index].text;
      final joins =
          _clause.kinds[index] == WordKind.conjunction &&
          const ['和', '跟'].contains(text);
      if (joins && steps.isNotEmpty && pending.isEmpty) {
        steps.last.text += text;
        glued = true;
        index += 1;
        continue;
      }
      if (_follows(index) && steps.isNotEmpty && pending.isEmpty) {
        steps.last.text += text;
        index += 1;
        continue;
      }
      final group = _groups[text];
      if (_clause.kinds[index] == WordKind.preposition && group != null) {
        final end = _groupEnd(index);
        final words = _parts.sublist(index, end).map((part) {
          return part.text;
        });
        final settles = _roles[index].title == RoleTitles.settledPlace;
        steps.add(
          OrderStep(
            settles ? 'где' : _groupTitle(index),
            pending + words.join(),
          ),
        );
        pending = '';
        index = end;
        continue;
      }
      if (_leads(index) && index + 1 < _parts.length) {
        pending += text;
        index += 1;
        continue;
      }
      final place =
          _clause.kinds[index] == WordKind.noun &&
          _roles[index].title == RoleTitles.place &&
          index + 1 < _parts.length &&
          _clause.kinds[index + 1] == WordKind.place;
      if (place) {
        pending += text;
        index += 1;
        continue;
      }
      final moment =
          const ['以后', '以前', '之后', '之前'].contains(text) &&
          _verbBefore(index) != null;
      if (moment) {
        steps.clear();
        steps.add(OrderStep('когда', _textOf(0, index + 1)));
        pending = '';
        index += 1;
        continue;
      }
      final title = _titleOf(index);
      final same = steps.isNotEmpty && steps.last.title == title;
      if (glued && steps.isNotEmpty) {
        steps.last.text += pending + text;
      } else if (same && (pending.isEmpty || _joined.contains(title))) {
        steps.last.text += pending + text;
      } else {
        steps.add(OrderStep(title, pending + text));
      }
      pending = '';
      glued = _clause.listed.contains(index);
      if (glued) {
        steps.last.text += '、';
      }
      index += 1;
    }
    if (pending.isNotEmpty) {
      steps.add(OrderStep('уточнение', pending));
    }
    return steps;
  }

  int _groupEnd(int start) {
    var end = start + 1;
    while (end < _parts.length) {
      final kind = _clause.kinds[end];
      final joins =
          const [
            WordKind.noun,
            WordKind.pronoun,
            WordKind.name,
            WordKind.place,
            WordKind.time,
            WordKind.number,
            WordKind.measure,
            WordKind.question,
            WordKind.affix,
          ].contains(kind) ||
          _parts[end].text == '的' ||
          _roles[end].title == RoleTitles.attribute;
      if (!joins) {
        break;
      }
      end += 1;
    }
    return end;
  }

  bool _isGoal(int index) {
    return const ['去', '来', '到', '回', '进', '上'].contains(_verbBefore(index));
  }

  bool _isAsked(int index) {
    return _roles.take(index).any((role) {
      return role.title == RoleTitles.pivot;
    });
  }

  String _groupTitle(int index) {
    final text = _parts[index].text;
    final timed = _clause.kinds
        .sublist(index, _groupEnd(index))
        .contains(WordKind.time);
    if (timed && text == '从') {
      return 'с какого времени';
    }
    if (timed && text == '到') {
      return 'до какого времени';
    }
    return _groups[text] ?? 'обстоятельства';
  }

  String _phraseTo(int index) {
    var start = index;
    while (start > 0 && _leads(start - 1)) {
      start -= 1;
    }
    final plural =
        index + 1 < _parts.length &&
        _roles[index + 1].title == RoleTitles.plural;
    return _textOf(start, plural ? index + 2 : index + 1);
  }

  int? _next(int from, bool Function(int index) fits) {
    for (var index = from; index < _parts.length; index += 1) {
      if (fits(index)) {
        return index;
      }
    }
    return null;
  }

  bool _isPredicate(int index) {
    return const [
      RoleTitles.predicate,
      RoleTitles.mainPredicate,
      RoleTitles.secondPredicate,
    ].contains(_roles[index].title);
  }

  String _textOf(int start, int end) {
    return _parts.sublist(start, end).map((part) {
      return part.text;
    }).join();
  }

  List<String> linkReasons() {
    return [
      for (var index = 0; index < _parts.length; index += 1)
        if (_clause.kinds[index] != WordKind.verb)
          if (_links[_parts[index].text] case final String order)
            'Часть со словом ${_parts[index].text} стоит первой: $order',
    ];
  }

  List<String> reasons() {
    final reasons = <String>[];
    for (var index = 0; index < _parts.length; index += 1) {
      final inside = _clause.isInsideDescription(index);
      final reason = inside ? null : _reasonAt(index);
      if (reason != null) {
        reasons.add(reason);
      }
    }
    return reasons;
  }

  List<String> commonReasons() {
    final reasons = <String>[];
    for (var index = 0; index < _parts.length; index += 1) {
      final title = _roles[index].title;
      final verb = _next(index + 1, _isPredicate);
      final text = _parts[index].text;
      final opens = title == RoleTitles.subject && index + 1 < _parts.length;
      if (opens && reasons.isEmpty) {
        reasons.add(
          '${_phraseTo(index)} стоит в начале: сначала называют, о ком или о '
          'чём речь, потом что о нём говорят',
        );
      }
      final modifies = const [
        RoleTitles.adverbial,
        RoleTitles.negation,
      ].contains(title);
      final adverb = modifies && _clause.kinds[index] == WordKind.adverb;
      if (adverb && verb != null) {
        reasons.add(
          title == RoleTitles.negation
              ? '$text стоит прямо перед тем, что отрицает: '
                    '${_parts[index + 1].text}'
              : '$text стоит перед ${_parts[verb].text}: наречие ставят после '
                    'подлежащего, но до глагола или признака',
        );
      }
    }
    return reasons;
  }

  String? _reasonAt(int index) {
    final part = _parts[index];
    final title = _roles[index].title;
    final action = _next(index + 1, _isPredicate);
    if (_clause.kinds[index] == WordKind.preposition) {
      return _groupReason(index, action);
    }
    if (_clause.kinds[index] == WordKind.question && _asks) {
      return '${part.text} стоит там, где будет ответ: порядок слов в вопросе '
          'такой же, как в ответе, вперёд вопросительное слово не выносят';
    }
    if (title == RoleTitles.time) {
      final told =
          action ??
          _next(index + 1, (next) {
            return _clause.kinds[next] == WordKind.number &&
                _roles[next].title != RoleTitles.time;
          });
      return told == null ? null : _timeReason(index, told);
    }
    if (part.text == '的' && index > 0 && index + 1 < _parts.length) {
      return _attributeReason(index);
    }
    switch (title) {
      case RoleTitles.object:
        return _objectReason(index);
      case RoleTitles.linked:
        return '${_phraseTo(index)} стоит после 是: слева о ком речь, справа '
            'кто это или что это';
      case RoleTitles.goal:
        return '${part.text} стоит после ${_verbBefore(index)}: сначала идут, '
            'потом делают, порядок слов повторяет порядок событий';
      case RoleTitles.secondPredicate:
        return _secondReason(index);
      case RoleTitles.quantity:
        return _verbBefore(index) == null
            ? null
            : '${_phraseTo(index)} стоит после глагола: сколько и как долго '
                  'называют за действием';
      case RoleTitles.estimateMark:
        return 'Оценка стоит после 得: сначала действие, потом, каким оно '
            'вышло';
      case RoleTitles.result:
      case RoleTitles.direction:
        final verb = _verbBefore(index);
        return verb == null
            ? null
            : '${part.text} стоит вплотную к $verb: итог или направление '
                  'приклеивают к глаголу';
      case RoleTitles.predicate:
        return _clause.kinds[index] == WordKind.adjective
            ? '${part.text} стоит на месте глагола: признак в китайском сам '
                  'служит сказуемым'
            : null;
      case RoleTitles.phraseParticle:
        return index + 1 == _parts.length
            ? '${part.text} стоит в самом конце: эта частица относится ко всей '
                  'фразе, а не к одному слову'
            : null;
    }
    return null;
  }

  String? _timeReason(int index, int action) {
    if (index > 0 && _roles[index - 1].title == RoleTitles.time) {
      return null;
    }
    var end = index;
    while (end < _parts.length &&
        end < action &&
        (_roles[end].title == RoleTitles.time ||
            _clause.kinds[end] == WordKind.number)) {
      end += 1;
    }
    return '${_textOf(index, end)} стоит до ${_parts[action].text}: сначала '
        'говорят, когда, а потом, что происходит. В конец, как по-русски, '
        'время не переносят';
  }

  String? _objectReason(int index) {
    final verb = _verbBefore(index);
    if (verb == null) {
      return null;
    }
    final phrase = _phraseTo(index);
    if (_clause.showsScene) {
      return '$phrase стоит после $verb: место уже названо, а новое, кто или '
          'что там, говорят в конце';
    }
    if (const ['有', '没有', '只有'].contains(verb)) {
      return '$phrase стоит после $verb: то, что есть или чего нет, называют '
          'последним';
    }
    return '$phrase стоит после $verb: то, на что направлено действие, идёт за '
        'глаголом';
  }

  String? _secondReason(int index) {
    final text = _parts[index].text;
    final chooses = _parts.take(index).any((part) {
      return const ['还是', '或者'].contains(part.text);
    });
    if (chooses) {
      return 'Варианты стоят по обе стороны от союза: оба построены одинаково, '
          'чтобы их было легко сравнить';
    }
    if (_isAsked(index)) {
      return '$text стоит после того, кого просят: сначала называют человека, '
          'потом что он сделает';
    }
    final verb = _verbBefore(index);
    return verb == null
        ? null
        : '$verb стоит раньше, чем $text: порядок слов повторяет порядок '
              'событий';
  }

  String? _groupReason(int index, int? action) {
    final group = _textOf(index, _groupEnd(index));
    if (_roles[index].title == RoleTitles.settledPlace) {
      return '$group стоит после ${_parts[index - 1].text}: где в итоге '
          'человек или предмет, говорят за глаголом';
    }
    if (_roles[index].title == RoleTitles.settledTarget) {
      return '$group стоит после ${_parts[index - 1].text}: сначала передают, '
          'потом называют, кому это досталось';
    }
    if (action == null) {
      return null;
    }
    final verb = _parts[action].text;
    if (_parts[index].text == '把') {
      return '$group стоит до $verb: с 把 предмет называют раньше, чем то, что '
          'с ним сделали';
    }
    if (_parts[index].text == '被') {
      return '$group стоит до $verb: того, кто это сделал, называют раньше '
          'самого действия';
    }
    final next = _clause.kinds[action] == WordKind.adjective
        ? 'сам признак'
        : 'само действие';
    return '$group стоит до $verb: сначала говорят, ${_groupTitle(index)}, '
        'потом $next';
  }

  String? _attributeReason(int index) {
    var head = index + 1;
    while (head + 1 < _parts.length && _leads(head)) {
      head += 1;
    }
    if (_clause.kinds[head] != WordKind.noun) {
      return null;
    }
    final described = _clause.description?.$2 == index;
    final start = described ? _clause.description!.$1 : index - 1;
    return '${_textOf(start, index + 1)} стоит до '
        '${_textOf(index + 1, head + 1)}: описание всегда идёт перед тем, что '
        'описывает';
  }

  String? _verbBefore(int index) {
    for (var back = index - 1; back >= 0; back -= 1) {
      if (_clause.kinds[back] == WordKind.verb && !_completes(back)) {
        var end = back + 1;
        while (end < index && (_completes(end) || _fails(end))) {
          end += 1;
        }
        return _textOf(back, end);
      }
    }
    return null;
  }

  bool _completes(int index) {
    return const [
      RoleTitles.result,
      RoleTitles.possibility,
      RoleTitles.repeated,
    ].contains(_roles[index].title);
  }

  bool _fails(int index) {
    return _roles[index].title == RoleTitles.possibility || _linksRepeat(index);
  }
}
