import 'clause.dart';
import 'function_words.dart';
import 'role_titles.dart';
import 'sentence_part.dart';

export 'role_titles.dart';

class WordRole {
  const WordRole(this.title, this.reason);

  final String title;
  final String reason;

  static WordRole of(Clause clause, int index) {
    return _RoleFinder(clause, index).find();
  }
}

class _RoleFinder {
  const _RoleFinder(this._clause, this._index);

  static const List<String> _kin = [
    '爸爸',
    '妈妈',
    '哥哥',
    '姐姐',
    '弟弟',
    '妹妹',
    '爷爷',
    '奶奶',
    '叔叔',
    '阿姨',
    '父母',
    '父亲',
    '母亲',
    '丈夫',
    '妻子',
    '爱人',
    '儿子',
    '女儿',
    '孩子',
    '家',
    '家人',
    '家里',
    '朋友',
    '男朋友',
    '女朋友',
    '同学',
    '同事',
    '老师',
    '学校',
    '公司',
    '班',
  ];
  static const List<String> _goals = ['去', '来', '到', '回', '进', '上'];
  static const List<String> _senders = ['让', '叫', '请', '使'];
  static const List<String> _outcomes = [
    '完',
    '好',
    '到',
    '懂',
    '错',
    '见',
    '干净',
    '清楚',
    '会',
    '成',
    '掉',
    '住',
    '满',
    '饱',
    '坏',
    '走',
    '倒',
    '光',
    '着',
    '动',
  ];
  static const List<String> _directions = [
    '来',
    '去',
    '上来',
    '上去',
    '下来',
    '下去',
    '进来',
    '进去',
    '出来',
    '出去',
    '回来',
    '回去',
    '过来',
    '过去',
    '起来',
  ];

  static const List<String> _moving = [
    '走',
    '跑',
    '来',
    '回',
    '开',
    '骑',
    '搬',
    '送',
    '飞',
    '坐',
    '寄',
    '拿',
    '带',
  ];
  static const List<String> _framing = [
    '是',
    '就是',
    '发现',
    '知道',
    '觉得',
    '说',
    '认为',
    '希望',
    '听说',
    '相信',
    '以为',
    '记得',
    '担心',
    '怕',
    '问',
    '看见',
    '听见',
  ];
  static const List<String> _opening = [
    '喜欢',
    '爱',
    '开始',
    '打算',
    '决定',
    '希望',
    '准备',
    '继续',
    '需要',
    '忘',
    '忘记',
    '记得',
    '学',
    '学习',
    '害怕',
    '怕',
    '讨厌',
    '习惯',
    '同意',
    '练习',
    '觉得',
  ];
  static const List<String> _personal = [
    '我',
    '你',
    '您',
    '他',
    '她',
    '它',
    '我们',
    '你们',
    '他们',
    '她们',
    '咱们',
    '自己',
    '大家',
  ];
  static const List<String> _steps = ['进', '出', '上', '下', '回', '过'];

  final Clause _clause;
  final int _index;

  List<SentencePart> get _parts {
    return _clause.parts;
  }

  SentencePart get _part {
    return _parts[_index];
  }

  SentencePart? get _previous {
    return _index == 0 ? null : _parts[_index - 1];
  }

  SentencePart? get _next {
    return _index + 1 < _parts.length ? _parts[_index + 1] : null;
  }

  WordKind get _kind {
    return _clause.kinds[_index];
  }

  WordKind? get _previousKind {
    return _index == 0 ? null : _clause.kinds[_index - 1];
  }

  WordKind? get _nextKind {
    return _index + 1 < _parts.length ? _clause.kinds[_index + 1] : null;
  }

  Iterable<int> get _before {
    return Iterable.generate(_index);
  }

  Iterable<int> get _after {
    return Iterable.generate(_parts.length - _index - 1, (offset) {
      return _index + 1 + offset;
    });
  }

  bool _isOutcome(int index) {
    if (index == 0 || _clause.kinds[index - 1] != WordKind.verb) {
      return false;
    }
    final text = _parts[index].text;
    final arrives = text == '到' && _moving.contains(_parts[index - 1].text);
    return _outcomes.contains(text) && !arrives;
  }

  bool _isRepeated(int index) {
    if (index == 0 || _clause.kinds[index] != WordKind.verb) {
      return false;
    }
    final text = _parts[index].text;
    final linked =
        index > 1 &&
        const ['一', '不', '没', '了'].contains(_parts[index - 1].text) &&
        _parts[index - 2].text == text;
    return linked || _parts[index - 1].text == text;
  }

  bool _isAction(int index) {
    if (_clause.kinds[index] != WordKind.verb ||
        _isOutcome(index) ||
        _isFailure(index) ||
        _isRepeated(index)) {
      return false;
    }
    if (_clause.isInsideDescription(index) &&
        !_clause.isInsideDescription(_index)) {
      return false;
    }
    final last = index + 1 == _parts.length;
    if (!last && _parts[index + 1].text == '的') {
      return false;
    }
    return _parts[index].text != '请' || last;
  }

  bool _acts(Iterable<int> indexes) {
    return indexes.any(_isAction);
  }

  bool _tells(Iterable<int> indexes) {
    return indexes.any((index) {
      return _isAction(index) ||
          (_clause.kinds[index] == WordKind.adjective &&
              (index + 1 == _parts.length || _parts[index + 1].text == '了'));
    });
  }

  bool _hasText(Iterable<int> indexes, List<String> texts) {
    return indexes.any((index) {
      return texts.contains(_parts[index].text);
    });
  }

  WordRole find() {
    final special = _described() ?? _special();
    if (special != null) {
      return special;
    }
    final literal = _kind == WordKind.measure || _kind == WordKind.verb;
    final fixed = functionWords[_part.text];
    if (fixed != null && !literal) {
      return WordRole(fixed.$1, fixed.$2);
    }
    switch (_kind) {
      case WordKind.question:
        return _question();
      case WordKind.time:
        return _describeTime();
      case WordKind.place:
        return _describePlace();
      case WordKind.modal:
        return _modal();
      case WordKind.adverb:
        return _adverb();
      case WordKind.adjective:
        return _adjective();
      case WordKind.verb:
        return _verb();
      case WordKind.number:
        return _number();
      case WordKind.measure:
        return _measure();
      case WordKind.preposition:
        return _preposition();
      case WordKind.conjunction:
        return const WordRole(
          RoleTitles.conjunction,
          'связывает части предложения, поэтому стоит между ними или перед '
          'второй частью',
        );
      case WordKind.particle:
        return const WordRole(
          'служебное слово',
          'само не переводится, меняет смысл соседних слов',
        );
      case WordKind.interjection:
        return const WordRole(
          RoleTitles.standalone,
          'с остальными словами грамматически не связана',
        );
      case WordKind.affix:
        return const WordRole('часть слова', 'приклеивается к соседнему слову');
      case WordKind.noun:
      case WordKind.pronoun:
      case WordKind.name:
      case WordKind.unknown:
        return _thing();
    }
  }

  WordRole? _special() {
    final previous = _previous;
    final next = _next;
    switch (_part.text) {
      case '一点儿':
        return next?.text == '也' || next?.text == '都'
            ? const WordRole(
                'усиление отрицания',
                'с 也 или 都 и отрицанием значит «совсем не», стоит до них',
              )
            : null;
      case '的':
        return next == null || _nextKind == WordKind.particle
            ? const WordRole(
                RoleTitles.attributeMark,
                'предмет после него не назвали: и так ясно, о чём речь',
              )
            : null;
      case '了':
        return _finished();
      case '得':
        if (_kind == WordKind.modal) {
          return WordRole(
            RoleTitles.modal,
            'читается děi, «надо»: стоит перед основным глаголом',
          );
        }
        return WordRole(
          RoleTitles.estimateMark,
          'стоит сразу после ${previous?.text ?? 'глагола'} и вводит ответ '
          'на вопрос «как?»',
        );
      case '不':
        if (_isFailure(_index + 1)) {
          return WordRole(
            RoleTitles.possibility,
            'стоит между ${previous!.text} и ${next!.text}: '
            'действие не получается',
          );
        }
        return next == null
            ? null
            : WordRole(
                RoleTitles.negation,
                'стоит прямо перед тем, что отрицает: ${next.text}',
              );
      case '很':
        if (next?.text == '多' && _index + 2 < _parts.length) {
          return const WordRole(
            RoleTitles.attribute,
            'вместе с 多 значит «много», стоит перед предметом',
          );
        }
        return next == null
            ? null
            : WordRole(
                RoleTitles.degree,
                'связывает подлежащее с признаком ${next.text} вместо 是',
              );
      case '是':
      case '就是':
        return _being();
      case '有':
      case '没有':
        return _kind == WordKind.verb
            ? _having()
            : const WordRole(
                RoleTitles.negation,
                'стоит перед глаголом: этого действия не было',
              );
      case '在':
        return _staying();
      case '给':
        return _giving();
      case '跟':
      case '和':
        return _joining();
      case '让':
      case '叫':
      case '请':
        return _sending();
      case '到':
        return _reaching();
      case '用':
        return _acts(_after.skip(1))
            ? const WordRole(
                RoleTitles.instrument,
                'вводит инструмент, «с помощью», поэтому стоит до действия',
              )
            : null;
      case '还是':
        return _kind == WordKind.conjunction
            ? const WordRole(
                RoleTitles.conjunction,
                'выбор «или» в вопросе: стоит между вариантами',
              )
            : const WordRole(
                RoleTitles.adverbial,
                'стоит перед глаголом: «всё-таки», «лучше уж»',
              );
    }
    return null;
  }

  WordRole _finished() {
    final previous = _previous;
    if (previous?.text == '不') {
      return const WordRole(
        RoleTitles.possibility,
        'читается liǎo; 不了 после глагола значит «не получается»',
      );
    }
    final ends = _next == null || _nextKind == WordKind.particle;
    if (!ends) {
      return WordRole(
        RoleTitles.finished,
        'стоит сразу после ${previous?.text ?? 'глагола'}: действие завершено',
      );
    }
    if (_hasText(_before, const ['太'])) {
      return const WordRole(
        RoleTitles.phraseParticle,
        'закрывает пару 太 … 了, поэтому стоит после признака',
      );
    }
    final closes =
        _hasText(_before, const ['把', '被']) ||
        (_index > 1 &&
            _outcomes.contains(previous!.text) &&
            _clause.kinds[_index - 2] == WordKind.verb);
    if (closes) {
      return const WordRole(
        RoleTitles.phraseParticle,
        'стоит в конце: дело сделано, итог налицо',
      );
    }
    if (_hasText(_before, const ['快', '快要', '就要', '将要'])) {
      return const WordRole(
        RoleTitles.phraseParticle,
        'стоит в конце: событие вот-вот случится',
      );
    }
    return const WordRole(
      RoleTitles.phraseParticle,
      'стоит в конце: положение изменилось, «уже»',
    );
  }

  WordRole _being() {
    if (_parts.last.text == '的' && _acts(_after)) {
      return const WordRole(
        RoleTitles.frame,
        'стоит перед подробностью, которую выделяет: когда, где или как',
      );
    }
    return const WordRole(
      RoleTitles.link,
      'стоит между двумя предметами: «это есть то»',
    );
  }

  WordRole _having() {
    final negative = _part.text == '没有';
    final place = _before.any((index) {
      return _parts[index].isKind(WordKind.place);
    });
    if (place) {
      return WordRole(
        RoleTitles.predicate,
        negative
            ? 'слева место, справа то, чего там нет'
            : 'слева место, справа то, что там находится',
      );
    }
    return WordRole(
      RoleTitles.predicate,
      negative
          ? 'слева тот, у кого нет, справа чего нет'
          : 'слева тот, у кого есть, справа что есть',
    );
  }

  WordRole _staying() {
    switch (_kind) {
      case WordKind.adverb:
        return const WordRole(
          RoleTitles.adverbial,
          'стоит перед глаголом: действие идёт прямо сейчас',
        );
      case WordKind.preposition:
        if (_previousKind == WordKind.verb) {
          return WordRole(
            RoleTitles.settledPlace,
            'стоит после ${_previous!.text}: где в итоге человек или предмет',
          );
        }
        return const WordRole(
          RoleTitles.place,
          'вводит место; вся группа с 在 стоит до действия',
        );
      default:
        return const WordRole(
          RoleTitles.predicate,
          'здесь это глагол «находиться», сразу за ним идёт место',
        );
    }
  }

  WordRole _giving() {
    if (_previousKind == WordKind.verb) {
      return WordRole(
        RoleTitles.settledTarget,
        'стоит после ${_previous!.text} и показывает, кому',
      );
    }
    return _kind == WordKind.preposition
        ? const WordRole(
            'обстоятельство адресата',
            'вводит того, кому или для кого, поэтому стоит до действия',
          )
        : const WordRole(
            RoleTitles.predicate,
            'глагол «дать»: сначала кому, потом что',
          );
  }

  WordRole _joining() {
    if (_kind == WordKind.conjunction) {
      return const WordRole(
        RoleTitles.conjunction,
        'соединяет два предмета: «и»',
      );
    }
    return const WordRole(
      'обстоятельство совместности',
      '«вместе с»: группа со спутником стоит до глагола',
    );
  }

  WordRole? _sending() {
    if (_part.text == '请' && _next != null) {
      final asks = const [
        WordKind.verb,
        WordKind.preposition,
        WordKind.adverb,
        WordKind.adjective,
      ].contains(_nextKind);
      if (asks) {
        return const WordRole(
          RoleTitles.politeness,
          '«пожалуйста»: стоит перед тем, о чём просят',
        );
      }
    }
    if (_acts(_after)) {
      return const WordRole(
        RoleTitles.predicate,
        'дальше стоит тот, кого просят, а за ним его действие',
      );
    }
    return _part.text == '叫'
        ? const WordRole(
            RoleTitles.predicate,
            '«зваться»: сразу за ним идёт имя',
          )
        : null;
  }

  WordRole? _reaching() {
    if (_kind == WordKind.preposition) {
      return const WordRole(
        RoleTitles.adverbial,
        'конечная точка, «до»: пара к 从',
      );
    }
    if (_previousKind == WordKind.verb) {
      return WordRole(
        RoleTitles.result,
        'стоит после ${_previous!.text}: действие достигло цели',
      );
    }
    return null;
  }

  WordRole _question() {
    if (_part.text == '几' && _nextKind == WordKind.measure) {
      return WordRole(
        RoleTitles.attribute,
        '«сколько» или «несколько»: стоит перед счётным словом ${_next!.text}',
      );
    }
    final wheres = const ['哪儿', '哪里'].contains(_part.text);
    if (wheres && _acts(_before)) {
      return WordRole(
        RoleTitles.place,
        'стоит после ${_lastAction()}, там же, где будет ответ',
      );
    }
    final states =
        const ['怎样', '怎么样'].contains(_part.text) &&
        _index > 0 &&
        (_next == null || _nextKind == WordKind.particle);
    if (states) {
      return const WordRole(
        RoleTitles.predicate,
        'спрашивает «каков?», стоит на месте ответа',
      );
    }
    if (_nextKind == WordKind.noun || _nextKind == WordKind.measure) {
      return WordRole(
        RoleTitles.attribute,
        'спрашивает о слове ${_next!.text}, поэтому стоит перед ним',
      );
    }
    if (_acts(_before)) {
      return WordRole(
        RoleTitles.object,
        'стоит после ${_lastAction()}, там же, где будет ответ',
      );
    }
    final asksHow = const ['怎么', '为什么', '怎样'].contains(_part.text);
    if (asksHow) {
      return const WordRole(
        RoleTitles.adverbial,
        'стоит перед глаголом, там же, где будет ответ',
      );
    }
    return _next == null
        ? const WordRole(RoleTitles.predicate, 'стоит там же, где будет ответ')
        : const WordRole(
            RoleTitles.subject,
            'стоит в начале, там же, где будет ответ',
          );
  }

  WordRole _describeTime() {
    if (_next?.text == '的') {
      return const WordRole(
        RoleTitles.attribute,
        'описывает то, что стоит после 的',
      );
    }
    return _acts(_before)
        ? const WordRole(
            RoleTitles.time,
            'уточняет время при соседнем действии',
          )
        : const WordRole(
            RoleTitles.time,
            'время ставят в начале или после подлежащего, но до глагола',
          );
  }

  WordRole _describePlace() {
    final previous = _previous;
    if (_index > 0 && _clause.isThing(_index - 1)) {
      return WordRole(
        RoleTitles.place,
        'уточняет место и стоит после ${previous!.text}, а не до него',
      );
    }
    if (_next?.text == '的') {
      return const WordRole(
        RoleTitles.attribute,
        'место, описывает слово после 的',
      );
    }
    if (_previousKind == WordKind.preposition) {
      return WordRole(RoleTitles.place, 'стоит сразу после ${previous!.text}');
    }
    final goal = _lastAction();
    if (goal != null) {
      return WordRole(
        _goals.contains(goal) ? RoleTitles.place : RoleTitles.object,
        'стоит сразу после $goal: где или куда',
      );
    }
    return _next?.text == '有' || _next?.text == '没有'
        ? const WordRole(
            RoleTitles.subject,
            'место стоит первым: дальше сказано, что там есть',
          )
        : const WordRole(RoleTitles.place, 'место стоит до действия');
  }

  WordRole _modal() {
    final next = _firstOf(_after, const [WordKind.verb, WordKind.adjective]);
    return WordRole(
      RoleTitles.modal,
      next == null
          ? 'показывает желание, умение или возможность'
          : 'стоит перед основным словом ${next.text}: желание, умение, '
                'возможность или необходимость',
    );
  }

  WordRole _adverb() {
    if (_part.text == '快' && _parts.last.text == '了') {
      return const WordRole(
        RoleTitles.adverbial,
        'вместе с 了 в конце значит «вот-вот»',
      );
    }
    final next = _firstOf(_after, const [
      WordKind.verb,
      WordKind.adjective,
      WordKind.modal,
    ]);
    if (_nextKind == WordKind.adjective) {
      return WordRole(
        RoleTitles.degree,
        'насколько сильно: стоит прямо перед признаком ${_next!.text}',
      );
    }
    return WordRole(
      RoleTitles.adverbial,
      next == null
          ? 'уточняет сказанное'
          : 'уточняет слово ${next.text}, поэтому стоит перед ним',
    );
  }

  WordRole _adjective() {
    final next = _next;
    final previous = _previous;
    if (_isFailure(_index)) {
      return _failure();
    }
    if (next?.text == '的') {
      return const WordRole(
        RoleTitles.attribute,
        '的 связывает его с предметом справа',
      );
    }
    if (next?.text == '地') {
      return const WordRole(RoleTitles.manner, 'с 地 отвечает на вопрос «как?»');
    }
    if (_hasText(_before, const ['得'])) {
      return const WordRole(
        RoleTitles.estimate,
        'стоит после 得: насколько хорошо, быстро, сильно',
      );
    }
    if (_nextKind == WordKind.noun) {
      return WordRole(
        RoleTitles.attribute,
        'стоит прямо перед словом ${next!.text}',
      );
    }
    if (_previousKind == WordKind.verb && _outcomes.contains(_part.text)) {
      return WordRole(
        RoleTitles.result,
        'чем кончилось действие ${previous!.text}',
      );
    }
    if (_nextKind == WordKind.verb) {
      return WordRole(
        RoleTitles.manner,
        'уточняет глагол ${next!.text}, стоит до него',
      );
    }
    if (_previousKind == WordKind.verb) {
      return WordRole(
        RoleTitles.object,
        'стоит после глагола ${previous!.text}',
      );
    }
    return const WordRole(
      RoleTitles.predicate,
      'признак сам служит сказуемым, 是 перед ним не нужно',
    );
  }

  WordRole _verb() {
    final previous = _previous;
    if (_isFailure(_index)) {
      return _failure();
    }
    final joined = _previousKind == WordKind.verb && previous!.text != '请';
    if (_isRepeated(_index)) {
      return const WordRole(
        RoleTitles.repeated,
        'глагол повторён: коротко и легко, а с 不 это вопрос «да или нет»',
      );
    }
    if (_isOutcome(_index)) {
      return WordRole(
        RoleTitles.result,
        'чем кончилось действие ${previous!.text}',
      );
    }
    if (joined && _directions.contains(_part.text)) {
      return WordRole(
        RoleTitles.direction,
        'куда идёт действие ${previous.text}: '
        '${_part.text.endsWith('去') ? 'от говорящего' : 'к говорящему'}',
      );
    }
    final moves = joined && !const ['去', '来'].contains(previous.text);
    if (moves && _steps.contains(_part.text)) {
      return WordRole(
        RoleTitles.direction,
        'в какую сторону идёт действие ${previous.text}, стоит сразу после него',
      );
    }
    if (_next?.text == '的') {
      return const WordRole(
        RoleTitles.attribute,
        'часть описания, которое 的 связывает с предметом',
      );
    }
    if (joined && _opening.contains(previous.text)) {
      return WordRole(
        RoleTitles.object,
        'что именно: стоит сразу после ${previous.text}',
      );
    }
    if (joined && const ['去', '来'].contains(previous.text)) {
      return WordRole(
        RoleTitles.goal,
        'зачем идут: стоит сразу после ${previous.text}',
      );
    }
    if (joined) {
      return WordRole(
        RoleTitles.secondPredicate,
        'стоит сразу после ${previous.text}, союз между ними не нужен',
      );
    }
    if (_previousKind == WordKind.modal) {
      return WordRole(
        RoleTitles.predicate,
        'основное действие, стоит после ${previous!.text}',
      );
    }
    if (!_acts(_before)) {
      final named = _before.any(_clause.isThing);
      return WordRole(
        RoleTitles.predicate,
        named
            ? 'что делают; стоит после подлежащего'
            : 'что делают или что происходит',
      );
    }
    if (_hasText(_before, const ['还是', '或者'])) {
      return const WordRole(
        RoleTitles.secondPredicate,
        'второй вариант, стоит после союза',
      );
    }
    if (_hasText(_before, _senders)) {
      return const WordRole(
        RoleTitles.secondPredicate,
        'что сделает тот, кого просят; стоит сразу после него',
      );
    }
    final frame = _lastAction();
    if (_framing.contains(frame)) {
      return WordRole(
        RoleTitles.predicate,
        'что делают в новой фразе после $frame',
      );
    }
    return _hasText(_before, const ['去', '来'])
        ? const WordRole(
            RoleTitles.goal,
            'зачем идут: стоит после 去 или 来 и места',
          )
        : const WordRole(
            RoleTitles.secondPredicate,
            'действия стоят в том порядке, в каком происходят',
          );
  }

  bool _isFailure(int index) {
    if (index < 2 || index >= _parts.length) {
      return false;
    }
    return _parts[index - 1].text == '不' &&
        _clause.kinds[index - 2] == WordKind.verb &&
        _outcomes.contains(_parts[index].text);
  }

  WordRole _failure() {
    return WordRole(
      RoleTitles.possibility,
      'результат, которого не вышло: стоит после '
      '${_parts[_index - 2].text}不',
    );
  }

  bool _isMoment(int index) {
    return index + 1 < _parts.length &&
        const [
          '以后',
          '以前',
          '之后',
          '之前',
          '后',
          '前',
        ].contains(_parts[index + 1].text);
  }

  bool _isClock(int index) {
    final pointed = index > 1 && '这那'.contains(_parts[index - 2].text);
    return !pointed &&
        const ['点', '点钟', '号', '月'].contains(_parts[index].text) &&
        !_acts(_before) &&
        _acts(_after);
  }

  WordRole _number() {
    final next = _next;
    if (_part.text == '半' && _index > 0 && _isClock(_index - 1)) {
      return const WordRole(RoleTitles.time, 'половина часа, часть времени');
    }
    if (_previous?.text == '第') {
      return const WordRole(RoleTitles.attribute, 'с 第 это порядковое число');
    }
    if (_nextKind == WordKind.noun) {
      return WordRole(
        RoleTitles.attribute,
        'стоит перед ${next!.text}, счётное слово здесь не нужно',
      );
    }
    if (_nextKind == WordKind.measure) {
      return WordRole(
        RoleTitles.attribute,
        'после числа обязательно счётное слово, здесь ${next!.text}',
      );
    }
    return _acts(_before)
        ? const WordRole(RoleTitles.count, 'стоит после глагола')
        : const WordRole(RoleTitles.count, 'стоит перед тем, что считают');
  }

  WordRole _measure() {
    if (_isMoment(_index)) {
      return WordRole(
        RoleTitles.time,
        'вместе со словом ${_next!.text} называет время',
      );
    }
    if (_isClock(_index)) {
      return const WordRole(
        RoleTitles.time,
        'время по часам или дата; стоит до глагола',
      );
    }
    if (_index > 1 && _parts[_index - 2].text == '第') {
      return const WordRole(
        RoleTitles.adverbial,
        'вместе с 第 отвечает на вопрос «который по счёту?»',
      );
    }
    if (_nextKind == WordKind.noun || _nextKind == WordKind.adjective) {
      return WordRole(
        RoleTitles.measure,
        'обязательно стоит между ${_previous?.text ?? 'числом'} и предметом',
      );
    }
    if (_index > 0 && '这那哪每'.contains(_previous!.text)) {
      return _acts(_before)
          ? const WordRole(
              RoleTitles.object,
              'заменяет сам предмет, когда и так ясно, о чём речь',
            )
          : const WordRole(
              RoleTitles.subject,
              'заменяет сам предмет, когда и так ясно, о чём речь',
            );
    }
    return _acts(_before)
        ? const WordRole(
            RoleTitles.quantity,
            'единица счёта: сколько или как долго, поэтому после глагола',
          )
        : const WordRole(RoleTitles.unit, 'стоит сразу после числа');
  }

  WordRole _preposition() {
    final next = _next;
    return WordRole(
      'вводит обстоятельство',
      next == null
          ? 'предлог'
          : 'управляет словом ${next.text}; вся группа стоит до глагола',
    );
  }

  WordRole? _described() {
    final range = _clause.description;
    if (range == null || !_clause.isInsideDescription(_index)) {
      return null;
    }
    final action = _clause.kinds.indexOf(WordKind.verb, range.$1);
    if (_index > action && _clause.isThing(_index)) {
      return WordRole(
        'дополнение внутри определения',
        'предмет действия ${_parts[action].text}; всё до 的 описывает '
            'слово справа',
      );
    }
    if (_kind == WordKind.verb) {
      return const WordRole(
        RoleTitles.attribute,
        'часть описания, которое 的 связывает с предметом',
      );
    }
    return null;
  }

  WordRole _thing() {
    final previous = _previous;
    final next = _next;
    if (next?.text == '的') {
      return const WordRole(
        RoleTitles.attribute,
        'чей или какой: описывает слово после 的',
      );
    }
    if (_nextKind == WordKind.place) {
      return WordRole(
        RoleTitles.place,
        'вместе со словом ${next!.text} называет место',
      );
    }
    if (previous?.text == '把') {
      return const WordRole(
        RoleTitles.directObject,
        'с этим предметом что-то сделали, поэтому 把 вынесло его вперёд',
      );
    }
    if (previous != null && _senders.contains(previous.text)) {
      return WordRole(
        RoleTitles.pivot,
        'кого просят (${previous.text}) и кто сделает следующее действие',
      );
    }
    if (_nextKind == WordKind.measure && _kind == WordKind.pronoun) {
      return WordRole(
        RoleTitles.attribute,
        'указывает на предмет; между ними нужно счётное слово ${next!.text}',
      );
    }
    final points = RegExp('[这那哪每]').hasMatch(_part.text);
    final qualified =
        _index + 2 < _parts.length &&
        _nextKind == WordKind.adjective &&
        _clause.kinds[_index + 2] == WordKind.noun;
    final leads = _nextKind == WordKind.unknown || qualified;
    if (points && leads) {
      return const WordRole(
        RoleTitles.attribute,
        'указывает, о каком предмете речь, и стоит перед ним',
      );
    }
    if (_nextKind == WordKind.noun) {
      final owns = _kin.contains(next!.text) || points;
      final describes = !_personal.contains(_part.text) || owns;
      if (describes && !_clause.listed.contains(_index)) {
        return WordRole(
          RoleTitles.attribute,
          'уточняет слово ${next.text}, поэтому стоит перед ним',
        );
      }
    }
    final governor = _governor();
    if (governor == '把') {
      return const WordRole(
        RoleTitles.directObject,
        'с этим предметом что-то сделали, поэтому 把 вынесло его вперёд',
      );
    }
    if (governor != null) {
      return WordRole(
        governor == '在' ? _placeTitle() : RoleTitles.governed,
        'стоит сразу после $governor',
      );
    }
    final action = _lastAction();
    if (action != null) {
      if (_framing.contains(action) && _tells(_after)) {
        return WordRole(
          RoleTitles.subject,
          'начинает новую фразу после $action: кто или что',
        );
      }
      if (action == '在') {
        return const WordRole(RoleTitles.place, 'стоит сразу после 在: где');
      }
      if (action == '是' || action == '就是') {
        return const WordRole(
          RoleTitles.linked,
          'стоит после 是: кто это или что это',
        );
      }
      if (action == '有' || action == '没有') {
        return WordRole(
          RoleTitles.object,
          'стоит после $action: что именно есть или чего нет',
        );
      }
      if (_clause.showsScene) {
        return WordRole(
          RoleTitles.object,
          'кто или что там находится: новое называют после $action',
        );
      }
      return _goals.contains(action)
          ? WordRole(
              RoleTitles.place,
              'куда направляются: стоит сразу после $action',
            )
          : WordRole(
              RoleTitles.object,
              'на что направлено действие $action, стоит после',
            );
    }
    final predicate = _firstOf(_after, const [
      WordKind.verb,
      WordKind.adjective,
      WordKind.modal,
      WordKind.number,
      WordKind.question,
    ]);
    if (_clause.isInsideDescription(_index)) {
      return const WordRole(
        'подлежащее внутри определения',
        'кто делает то, что описано перед 的',
      );
    }
    if (predicate == null) {
      return const WordRole(
        RoleTitles.topic,
        'названо отдельно: о чём пойдёт речь',
      );
    }
    if (_previousKind == WordKind.pronoun && !_kin.contains(_part.text)) {
      return const WordRole(
        RoleTitles.topic,
        'предмет разговора вынесен вперёд, перед сказуемым',
      );
    }
    return const WordRole(
      RoleTitles.subject,
      'о ком или о чём речь; стоит до сказуемого',
    );
  }

  String _placeTitle() {
    final settles = _before.any((index) {
      return _parts[index].text == '在' &&
          index > 0 &&
          _clause.kinds[index - 1] == WordKind.verb;
    });
    return settles ? RoleTitles.settledPlace : RoleTitles.place;
  }

  String? _lastAction() {
    for (var index = _index - 1; index >= 0; index -= 1) {
      if (_isAction(index)) {
        return _parts[index].text;
      }
    }
    return null;
  }

  String? _governor() {
    for (var index = _index - 1; index >= 0; index -= 1) {
      if (_clause.kinds[index] == WordKind.preposition) {
        return _parts[index].text;
      }
      final passes = const [
        WordKind.noun,
        WordKind.pronoun,
        WordKind.name,
        WordKind.number,
        WordKind.measure,
        WordKind.adjective,
      ].contains(_clause.kinds[index]);
      if (!passes && _parts[index].text != '的') {
        return null;
      }
    }
    return null;
  }

  SentencePart? _firstOf(Iterable<int> indexes, List<WordKind> kinds) {
    for (final index in indexes) {
      if (kinds.contains(_clause.kinds[index])) {
        return _parts[index];
      }
    }
    return null;
  }
}
