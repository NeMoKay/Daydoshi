import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/analysis/sentence.dart';
import '../../domain/practice/phrase_exercise.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/word.dart';
import '../screens/analysis_screen.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import 'listening_buttons.dart';
import 'phrase_board.dart';
import 'practice_summary.dart';
import 'trainer_frame.dart';

Future<void> openPhrases(
  BuildContext context, {
  required int level,
  bool byEar = false,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return PhraseScreen(level: level, byEar: byEar);
      },
    ),
  );
}

class PhraseScreen extends StatefulWidget {
  const PhraseScreen({super.key, required this.level, required this.byEar});

  final int level;
  final bool byEar;

  @override
  State<PhraseScreen> createState() {
    return _PhraseScreenState();
  }
}

class _PhraseScreenState extends State<PhraseScreen> {
  static final List<LogicalKeyboardKey> _places = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  List<PhraseExercise> _exercises = const [];
  int _index = 0;
  int _right = 0;
  int _combo = 0;
  bool _checked = false;
  bool _started = false;

  PhraseExercise? get _exercise {
    return _index < _exercises.length ? _exercises[_index] : null;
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
    final practice = StudyScope.of(context).practice;
    _exercises = widget.byEar
        ? practice.dictation(widget.level)
        : practice.phrases(widget.level);
    _index = 0;
    _right = 0;
    _combo = 0;
    _checked = false;
    _speakWhenShown();
  }

  void _speakWhenShown() {
    if (!widget.byEar) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _speak();
      }
    });
  }

  void _speak({double? rate}) {
    final exercise = _exercise;
    if (exercise != null) {
      ServicesScope.of(context).speaker
          .play(SpeechAssets.example(exercise.example), rate: rate);
    }
  }

  void _check() {
    final exercise = _exercise;
    if (exercise == null || !exercise.isFull || _checked) {
      return;
    }
    setState(() {
      _checked = true;
      if (exercise.isRight) {
        _right += 1;
        _combo += 1;
      } else {
        _combo = 0;
      }
    });
    StudyScope.of(context).recordPractice(
      widget.byEar ? PracticeKind.hearing : PracticeKind.phrase,
      topic: '${exercise.example.wordId}',
      passed: exercise.isRight,
    );
    _speak();
  }

  void _next() {
    setState(() {
      _index += 1;
      _checked = false;
    });
    _speakWhenShown();
  }

  void _place(int index) {
    final exercise = _exercise;
    if (exercise == null || _checked || index >= exercise.tiles.length) {
      return;
    }
    setState(() {
      exercise.place(index);
    });
  }

  bool _handleKey(LogicalKeyboardKey key) {
    final exercise = _exercise;
    if (exercise == null) {
      return false;
    }
    final place = _places.indexOf(key);
    if (place >= 0) {
      _place(place);
      return true;
    }
    if (key == LogicalKeyboardKey.backspace && !_checked) {
      setState(exercise.takeLast);
      return true;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (_checked) {
        _next();
      } else {
        _check();
      }
      return true;
    }
    final audible = widget.byEar || _checked;
    if (key == LogicalKeyboardKey.keyR && audible) {
      _speak();
      return true;
    }
    if (key == LogicalKeyboardKey.keyS && audible) {
      _speak(rate: Speaker.slowRate);
      return true;
    }
    return false;
  }

  List<Word> _wordsOf(List<PhraseExercise> exercises) {
    final controller = StudyScope.of(context);
    return [
      for (final exercise in exercises)
        ?controller.wordById(exercise.example.wordId),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final exercise = _exercise;
    if (exercise == null) {
      return Scaffold(
        body: PracticeSummary(
          right: _right,
          total: _exercises.length,
          words: _wordsOf(_exercises),
          onAgain: () {
            setState(_begin);
          },
        ),
      );
    }
    return Scaffold(
      body: TrainerFrame(
        title: widget.byEar ? 'Диктант' : 'Собери фразу',
        position: _index + 1,
        total: _exercises.length,
        passed: _index,
        combo: _combo,
        step: _index,
        width: 820,
        onKey: _handleKey,
        card: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 18),
                  child: Column(
                    children: [
                      if (widget.byEar) ...[
                        ListeningButtons(
                          asset: SpeechAssets.example(exercise.example),
                          size: 72,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Собери то, что слышишь. Есть лишние карточки.',
                          style: AppText.muted(context),
                        ),
                      ] else
                        Text(
                          exercise.example.translation,
                          textAlign: TextAlign.center,
                          style: AppText.heading(context, size: 24),
                        ),
                      const SizedBox(height: 22),
                      PhraseBoard(
                        exercise: exercise,
                        checked: _checked,
                        onPlace: _place,
                        onTakeBack: (index) {
                          setState(() {
                            exercise.takeBack(index);
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_checked) PhraseVerdict(exercise: exercise),
          ],
        ),
        controls: PillButton(
          label: _checked ? 'Дальше' : 'Проверить',
          color: palette.strong,
          foreground: palette.onStrong,
          onPressed: _checked
              ? _next
              : exercise.isFull
              ? _check
              : null,
        ),
      ),
    );
  }
}

class PhraseVerdict extends StatelessWidget {
  const PhraseVerdict({super.key, required this.exercise});

  final PhraseExercise exercise;

  Sentence get _sentence {
    return Sentence(
      number: 1,
      parts: exercise.parts,
      translation: exercise.example.translation,
      audio: SpeechAssets.example(exercise.example),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final isRight = exercise.isRight;
    final reasons = isRight
        ? const <String>[]
        : StudyScope.of(context).texts.guide.orderOf(_sentence).reasons;
    return VerdictStrip(
      verdict: isRight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRight ? 'Верно!' : 'Правильно так:',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  exercise.example.chinese,
                  style: AppText.hanzi(context, size: 26).copyWith(
                    height: 1.3,
                    color: isRight ? palette.onRight : palette.onWrong,
                  ),
                ),
                Text(exercise.example.pinyin),
                Text(exercise.example.translation),
                for (final reason in reasons.take(2))
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(reason),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ListeningButtons(
                asset: SpeechAssets.example(exercise.example),
                size: 48,
              ),
              const SizedBox(height: 10),
              PillButton(
                label: 'Разобрать',
                compact: true,
                color: palette.surface,
                foreground: palette.text,
                onPressed: () {
                  openAnalysis(context, sentences: [_sentence], number: 1);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
