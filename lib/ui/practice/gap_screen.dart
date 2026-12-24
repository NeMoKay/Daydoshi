import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/practice/gap_exercise.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/word.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/pressable.dart';
import 'listening_buttons.dart';
import 'practice_summary.dart';
import 'trainer_frame.dart';

Future<void> openGaps(BuildContext context, {required int level}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return GapScreen(level: level);
      },
    ),
  );
}

class GapScreen extends StatefulWidget {
  const GapScreen({super.key, required this.level});

  final int level;

  @override
  State<GapScreen> createState() {
    return _GapScreenState();
  }
}

class _GapScreenState extends State<GapScreen> {
  static final List<LogicalKeyboardKey> _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
  ];

  List<GapExercise> _exercises = const [];
  int _index = 0;
  int _right = 0;
  int _combo = 0;
  Word? _chosen;
  bool _started = false;

  GapExercise? get _exercise {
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
    _exercises = StudyScope.of(context).practice.gaps(widget.level);
    _index = 0;
    _right = 0;
    _combo = 0;
    _chosen = null;
  }

  void _choose(Word word) {
    final exercise = _exercise;
    if (exercise == null || _chosen != null) {
      return;
    }
    final passed = word.id == exercise.word.id;
    setState(() {
      _chosen = word;
      if (passed) {
        _right += 1;
        _combo += 1;
      } else {
        _combo = 0;
      }
    });
    StudyScope.of(context).recordPractice(
      PracticeKind.gap,
      topic: '${exercise.word.id}',
      passed: passed,
    );
    _speak();
  }

  void _speak() {
    ServicesScope.of(context).speaker
        .play(SpeechAssets.example(_exercise!.example));
  }

  void _next() {
    setState(() {
      _index += 1;
      _chosen = null;
    });
  }

  bool _handleKey(LogicalKeyboardKey key) {
    final exercise = _exercise;
    if (exercise == null) {
      return false;
    }
    final place = _keys.indexOf(key);
    if (place >= 0) {
      _choose(exercise.options[place]);
      return true;
    }
    final goesOn =
        key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space;
    if (goesOn && _chosen != null) {
      _next();
      return true;
    }
    if (key == LogicalKeyboardKey.keyR && _chosen != null) {
      _speak();
      return true;
    }
    return false;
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
          words: [for (final exercise in _exercises) exercise.word],
          onAgain: () {
            setState(_begin);
          },
        ),
      );
    }
    final chosen = _chosen;
    return Scaffold(
      body: TrainerFrame(
        title: 'Вставь слово',
        position: _index + 1,
        total: _exercises.length,
        passed: _index,
        combo: _combo,
        step: _index,
        onKey: _handleKey,
        card: GapCard(
          exercise: exercise,
          chosen: chosen?.hanzi,
          onChoose: _choose,
        ),
        controls: PillButton(
          label: 'Дальше',
          color: palette.strong,
          foreground: palette.onStrong,
          onPressed: chosen == null ? null : _next,
        ),
      ),
    );
  }
}

class GapCard extends StatelessWidget {
  const GapCard({
    super.key,
    required this.exercise,
    required this.chosen,
    required this.onChoose,
  });

  final GapExercise exercise;
  final String? chosen;
  final ValueChanged<Word> onChoose;

  @override
  Widget build(BuildContext context) {
    final answered = chosen != null;
    final isRight = chosen == exercise.word.hanzi;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(30, 24, 30, 20),
              child: Column(
                children: [
                  GapSentence(exercise: exercise, chosen: chosen),
                  const SizedBox(height: 14),
                  Text(
                    exercise.example.translation,
                    textAlign: TextAlign.center,
                    style: AppText.body(context).copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 30),
                  GapOptions(
                    exercise: exercise,
                    chosen: chosen,
                    onChoose: onChoose,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (answered)
          VerdictStrip(
            verdict: isRight,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRight
                            ? 'Верно!'
                            : 'Нужно ${exercise.word.hanzi}: '
                                  '${exercise.word.pinyin}, '
                                  '${exercise.word.gloss}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(exercise.example.pinyin),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                ListeningButtons(
                  asset: SpeechAssets.example(exercise.example),
                  size: 52,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class GapSentence extends StatelessWidget {
  const GapSentence({
    super.key,
    required this.exercise,
    required this.chosen,
    this.reveals = true,
  });

  final GapExercise exercise;
  final String? chosen;
  final bool reveals;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final style = AppText.hanzi(context, size: 36).copyWith(height: 1.7);
    final chosen = this.chosen;
    final isRight = chosen == exercise.word.hanzi;
    final color = chosen == null
        ? palette.surfaceMuted
        : !reveals
        ? palette.highlight
        : isRight
        ? palette.right
        : palette.wrong;
    final ink = chosen == null
        ? palette.text
        : !reveals
        ? palette.onHighlight
        : isRight
        ? palette.onRight
        : palette.onWrong;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: exercise.before),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              constraints: const BoxConstraints(minWidth: 74),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                chosen ?? '？',
                textAlign: TextAlign.center,
                style: style.copyWith(height: 1.3, color: ink),
              ),
            ),
          ),
          TextSpan(text: exercise.after),
        ],
      ),
      textAlign: TextAlign.center,
      style: style,
    );
  }
}

class GapOptions extends StatelessWidget {
  const GapOptions({
    super.key,
    required this.exercise,
    required this.chosen,
    required this.onChoose,
    this.reveals = true,
  });

  final GapExercise exercise;
  final String? chosen;
  final ValueChanged<Word> onChoose;
  final bool reveals;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 14,
      children: [
        for (final option in exercise.options)
          _GapOption(
            word: option,
            answered: reveals && chosen != null,
            chosen: chosen == option.hanzi,
            isRight: option.id == exercise.word.id,
            onPressed: () {
              onChoose(option);
            },
          ),
      ],
    );
  }
}

class _GapOption extends StatelessWidget {
  const _GapOption({
    required this.word,
    required this.answered,
    required this.chosen,
    required this.isRight,
    required this.onPressed,
  });

  final Word word;
  final bool answered;
  final bool chosen;
  final bool isRight;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    var color = chosen ? palette.highlight : palette.surface;
    var ink = chosen ? palette.onHighlight : palette.text;
    if (answered && isRight) {
      color = palette.right;
      ink = palette.onRight;
    } else if (answered && chosen) {
      color = palette.wrong;
      ink = palette.onWrong;
    }
    return AnimatedOpacity(
      opacity: answered && !isRight && !chosen ? 0.5 : 1,
      duration: const Duration(milliseconds: 160),
      child: Pressable(
        semanticLabel: word.hanzi,
        color: color,
        radius: 22,
        depth: PaperDepth.card,
        onPressed: answered ? null : onPressed,
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
        child: ExcludeSemantics(
          child: Column(
            children: [
              Text(
                answered ? word.pinyin : ' ',
                style: AppText.pinyin(
                  context,
                  size: 15,
                ).copyWith(height: 1.2, color: ink),
              ),
              Text(
                word.hanzi,
                style: AppText.hanzi(
                  context,
                  size: 34,
                ).copyWith(height: 1.25, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
