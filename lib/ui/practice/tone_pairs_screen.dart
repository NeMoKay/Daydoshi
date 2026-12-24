import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/practice/tone_pairs.dart';
import '../../domain/tone_exercise.dart';
import '../lesson/tone_card.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/hanzi_tiles.dart';
import '../widgets/pressable.dart';
import '../widgets/tone_guide.dart';
import '../widgets/tone_shape.dart';
import 'listening_buttons.dart';
import 'practice_summary.dart';
import 'tone_pair_map.dart';
import 'trainer_frame.dart';

Future<void> openTonePairs(
  BuildContext context, {
  required int level,
  TonePair? only,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return TonePairsScreen(level: level, only: only);
      },
    ),
  );
}

class TonePairsScreen extends StatefulWidget {
  const TonePairsScreen({super.key, required this.level, this.only});

  final int level;
  final TonePair? only;

  @override
  State<TonePairsScreen> createState() {
    return _TonePairsScreenState();
  }
}

class _TonePairsScreenState extends State<TonePairsScreen> {
  static final Map<LogicalKeyboardKey, int> _tones = {
    LogicalKeyboardKey.digit1: 1,
    LogicalKeyboardKey.digit2: 2,
    LogicalKeyboardKey.digit3: 3,
    LogicalKeyboardKey.digit4: 4,
    LogicalKeyboardKey.digit5: 5,
    LogicalKeyboardKey.numpad1: 1,
    LogicalKeyboardKey.numpad2: 2,
    LogicalKeyboardKey.numpad3: 3,
    LogicalKeyboardKey.numpad4: 4,
    LogicalKeyboardKey.numpad5: 5,
  };

  List<TonePairQuestion> _questions = const [];
  int _index = 0;
  int _right = 0;
  int _combo = 0;
  bool _started = false;

  TonePairQuestion? get _question {
    return _index < _questions.length ? _questions[_index] : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _begin();
    }
  }

  void _begin() {
    final trainer = StudyScope.of(context).practice.tonePairs(widget.level);
    _questions = trainer.lesson(only: widget.only);
    _index = 0;
    _right = 0;
    _combo = 0;
    _speakWhenShown();
  }

  void _speakWhenShown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _speak();
      }
    });
  }

  void _speak({double? rate}) {
    final question = _question;
    if (question != null) {
      ServicesScope.of(context).speaker
          .play(SpeechAssets.word(question.word)!, rate: rate);
    }
  }

  void _choose(int tone) {
    final question = _question;
    if (question == null || question.isComplete) {
      return;
    }
    setState(() {
      question.choose(tone);
      if (question.isRight) {
        _right += 1;
        _combo += 1;
      } else if (question.isComplete) {
        _combo = 0;
      }
    });
    if (question.isComplete) {
      StudyScope.of(context).recordPractice(
        PracticeKind.tonePair,
        topic: question.pair.code,
        passed: question.isRight,
      );
      _speak();
    }
  }

  void _next() {
    setState(() {
      _index += 1;
    });
    _speakWhenShown();
  }

  bool _handleKey(LogicalKeyboardKey key) {
    final question = _question;
    if (question == null) {
      return false;
    }
    final tone = _tones[key];
    if (tone != null) {
      _choose(tone);
      return true;
    }
    if (key == LogicalKeyboardKey.backspace) {
      setState(question.undo);
      return true;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      if (question.isComplete) {
        _next();
      } else {
        _speak();
      }
      return true;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _speak();
      return true;
    }
    if (key == LogicalKeyboardKey.keyS) {
      _speak(rate: Speaker.slowRate);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final question = _question;
    if (question == null) {
      return Scaffold(
        body: PracticeSummary(
          right: _right,
          total: _questions.length,
          words: [for (final question in _questions) question.word],
          onAgain: () {
            setState(_begin);
          },
          child: Padding(
            padding: const EdgeInsets.only(top: 18),
            child: TonePairMap(
              trainer: StudyScope.of(context).practice.tonePairs(widget.level),
              cellHeight: 44,
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: TrainerFrame(
        title: 'Пары тонов',
        position: _index + 1,
        total: _questions.length,
        passed: _index,
        combo: _combo,
        step: _index,
        onKey: _handleKey,
        card: _TonePairCard(
          question: question,
          onUndo: () {
            setState(question.undo);
          },
        ),
        controls: question.isComplete
            ? PillButton(
                label: 'Дальше',
                color: palette.strong,
                foreground: palette.onStrong,
                onPressed: _next,
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final tone in ToneExercise.tones)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: _SmallTone(tone: tone, onPressed: _choose),
                    ),
                  const SizedBox(width: 10),
                  RoundIconButton(
                    icon: AppIcons.lightbulb,
                    tooltip: 'Памятка по тонам',
                    color: palette.surface,
                    foreground: palette.text,
                    size: 48,
                    onPressed: () {
                      showToneGuide(context);
                    },
                  ),
                ],
              ),
      ),
    );
  }
}

class _SmallTone extends StatelessWidget {
  const _SmallTone({required this.tone, required this.onPressed});

  final int tone;
  final ValueChanged<int> onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 76,
      child: FittedBox(
        child: SizedBox(
          width: 126,
          child: ToneButton(
            tone: tone,
            onPressed: () {
              onPressed(tone);
            },
          ),
        ),
      ),
    );
  }
}

class _TonePairCard extends StatelessWidget {
  const _TonePairCard({required this.question, required this.onUndo});

  final TonePairQuestion question;
  final VoidCallback onUndo;

  String get _verdict {
    final heard = question.heard == question.pair
        ? ''
        : ' В речи тоны меняются, поэтому слышно ${question.heard}.';
    if (question.isRight) {
      return 'Верно, это ${question.pair}.$heard';
    }
    return 'Это ${question.pair}, а не ${question.answer}.$heard';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final complete = question.isComplete;
    final word = question.word;
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 660,
                child: Column(
                  children: [
                    if (complete)
                      HanziTiles(word: word, cell: 112)
                    else ...[
                      Text(
                        'Какие тоны ты слышишь?',
                        style: AppText.heading(context, size: 22),
                      ),
                      const SizedBox(height: 20),
                      ListeningButtons(asset: SpeechAssets.word(word)!),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var place = 0; place < 2; place += 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: _PairSlot(
                              tone: question.chosenAt(place),
                              active: !complete && question.position == place,
                              onPressed: complete || question.position != 1
                                  ? null
                                  : onUndo,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        VerdictStrip(
          verdict: complete ? question.isRight : null,
          child: complete
              ? Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _verdict,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text('${word.pinyin}, ${word.gloss}'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ListeningButtons(asset: SpeechAssets.word(word)!, size: 52),
                  ],
                )
              : Center(
                  child: Text(
                    'Нажми два тона подряд или клавиши от 1 до 5',
                    style: AppText.body(context)
                        .copyWith(color: palette.textMuted),
                  ),
                ),
        ),
      ],
    );
  }
}

class _PairSlot extends StatelessWidget {
  const _PairSlot({
    required this.tone,
    required this.active,
    required this.onPressed,
  });

  final int? tone;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final tone = this.tone;
    return Pressable(
      semanticLabel: tone == null ? 'Пустой тон' : toneTitle(tone),
      color: tone == null
          ? palette.surfaceMuted
          : Color.lerp(palette.card, palette.toneColor(tone), 0.16)!,
      radius: 26,
      onPressed: onPressed,
      child: Container(
        width: 150,
        height: 112,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            width: 3,
            color: active ? palette.highlight : Colors.transparent,
          ),
        ),
        child: tone == null
            ? Text(active ? '?' : '', style: AppText.display(context, size: 30))
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ToneShape(
                    tone: tone,
                    color: palette.toneColor(tone),
                    size: const Size(52, 38),
                  ),
                  const SizedBox(height: 8),
                  Text(toneTitle(tone), style: AppText.muted(context)),
                ],
              ),
      ),
    );
  }
}
