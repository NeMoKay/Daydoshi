import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/study_controller.dart';
import '../../domain/learning_plan.dart';
import '../../domain/study_event.dart';
import '../../domain/study_session.dart';
import '../../domain/study_task.dart';
import '../../domain/tone_exercise.dart';
import '../../domain/word.dart';
import '../../domain/word_example.dart';
import '../../domain/writing_exercise.dart';
import '../lesson/lesson_frame.dart';
import '../lesson/meaning_card.dart';
import '../lesson/speaking_card.dart';
import '../lesson/tone_card.dart';
import '../lesson/writing_card.dart';
import '../plural.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/example_card.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';
import '../widgets/tone_guide.dart';

Future<void> openTraining(
  BuildContext context, {
  required String title,
  required LearningPlan plan,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return TrainingScreen(
          session: StudySession(title: title, tasks: plan.tasks),
        );
      },
    ),
  );
}

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key, required this.session});

  final StudySession session;

  @override
  State<TrainingScreen> createState() {
    return _TrainingScreenState();
  }
}

class _TrainingScreenState extends State<TrainingScreen>
    with SingleTickerProviderStateMixin {
  static const double _maximumWidth = 620;
  static const int _lastStage = 2;
  static const Duration _toneAnswerTime = Duration(milliseconds: 1700);
  static final Map<LogicalKeyboardKey, int> _toneKeys = {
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

  late final AnimationController _flight = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late StudySession _session = widget.session;
  StudyTask? _task;
  WritingExercise? _exercise;
  ToneExercise? _tones;
  Timer? _next;
  List<WordExample> _examples = const [];
  bool _started = false;
  bool _showsExamples = false;
  bool _examplesOpened = false;
  bool? _verdict;
  bool? _suggestion;
  int _stage = 0;
  int _step = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _prepare(StudyScope.of(context));
    }
  }

  @override
  void dispose() {
    _next?.cancel();
    _flight.dispose();
    super.dispose();
  }

  void _prepare(StudyController controller) {
    final task = _session.current;
    _task = task;
    _step += 1;
    _stage = 0;
    _verdict = null;
    _suggestion = null;
    _showsExamples = false;
    _examplesOpened = false;
    _flight.value = 0;
    _examples = task == null ? const [] : controller.examplesFor(task.word);
    _exercise = task?.mode == StudyMode.writing
        ? controller.writingFor(task!.word)
        : null;
    _tones = task?.mode == StudyMode.tones
        ? controller.tonesFor(task!.word)
        : null;
    if (_tones != null) {
      _speakWhenShown(task!);
    }
  }

  void _speak(Word word) {
    final asset = SpeechAssets.word(word);
    if (asset != null) {
      ServicesScope.of(context).speaker.play(asset);
    }
  }

  void _speakAutomatically(Word word) {
    if (StudyScope.of(context).settings.speaksWords) {
      _speak(word);
    }
  }

  void _speakWhenShown(StudyTask task) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _task == task) {
        _speakAutomatically(task.word);
      }
    });
  }

  void _chooseTone(int tone) {
    final task = _task;
    final tones = _tones;
    if (task == null || tones == null || _verdict != null || _showsExamples) {
      return;
    }
    if (tones.isComplete) {
      return;
    }
    setState(() {
      tones.choose(tone);
      if (tones.isComplete) {
        _suggestion = tones.mistakes == 0;
      }
    });
    if (!tones.isComplete) {
      return;
    }
    _speakAutomatically(task.word);
    if (tones.mistakes == 0) {
      _next = Timer(_toneAnswerTime, () {
        _answer(true);
      });
    }
  }

  void _returnToTone(int position) {
    setState(() {
      _tones?.returnTo(position);
    });
  }

  void _continueTones(ToneExercise tones) {
    if (tones.isComplete) {
      _answer(tones.mistakes == 0);
    } else {
      _speak(_task!.word);
    }
  }

  void _reveal() {
    final task = _task;
    if (task == null || _verdict != null) {
      return;
    }
    if (_showsExamples) {
      setState(() {
        _examplesOpened = true;
      });
      return;
    }
    final tones = _tones;
    if (tones != null) {
      _continueTones(tones);
      return;
    }
    if (task.mode == StudyMode.writing || _stage >= _lastStage) {
      return;
    }
    setState(() {
      _stage += 1;
    });
    if (_stage == _lastStage) {
      _speakAutomatically(task.word);
    }
  }

  void _hint() {
    if (_tones != null && !_showsExamples) {
      _next?.cancel();
      showToneGuide(context);
      return;
    }
    final exercise = _exercise;
    if (_showsExamples || exercise == null) {
      _reveal();
      return;
    }
    setState(exercise.showHint);
  }

  void _toggleExamples() {
    if (_verdict != null || _examples.isEmpty) {
      return;
    }
    _next?.cancel();
    setState(() {
      _showsExamples = !_showsExamples;
    });
  }

  Future<void> _answer(bool passed) async {
    if (_task == null || _verdict != null || _showsExamples) {
      return;
    }
    _next?.cancel();
    final controller = StudyScope.of(context);
    setState(() {
      _verdict = passed;
    });
    controller.answer(_session, passed: passed);
    await _flyAway(controller);
  }

  Future<void> _skip() async {
    if (_task == null || _verdict != null || _showsExamples) {
      return;
    }
    _next?.cancel();
    final controller = StudyScope.of(context);
    setState(() {
      _verdict = true;
    });
    controller.markCurrentKnown(_session);
    await _flyAway(controller);
  }

  Future<void> _flyAway(StudyController controller) async {
    try {
      if (MediaQuery.disableAnimationsOf(context)) {
        _flight.value = 1;
      } else {
        await _flight.forward(from: 0).orCancel;
      }
    } on TickerCanceled {
      return;
    }
    setState(() {
      _prepare(controller);
    });
  }

  void _continueWith(LearningPlan plan) {
    setState(() {
      _session = StudySession(title: _session.title, tasks: plan.tasks);
      _prepare(StudyScope.of(context));
    });
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    final task = _task;
    if (task == null) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      _reveal();
      return KeyEventResult.handled;
    }
    final tones = _tones;
    if (tones != null && !tones.isComplete) {
      final tone = _toneKeys[key];
      if (tone != null) {
        _chooseTone(tone);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.backspace) {
        _returnToTone(tones.index - 1);
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.digit1) {
      _answer(false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.digit2) {
      _answer(true);
      return KeyEventResult.handled;
    }
    if (event.physicalKey == PhysicalKeyboardKey.keyR) {
      _speak(task.word);
      return KeyEventResult.handled;
    }
    if (event.physicalKey == PhysicalKeyboardKey.keyE) {
      _toggleExamples();
      return KeyEventResult.handled;
    }
    if (event.physicalKey == PhysicalKeyboardKey.keyH) {
      _hint();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  String get _title {
    switch (_task?.mode) {
      case StudyMode.meaning:
        return 'Прочитай и переведи';
      case StudyMode.tones:
        return 'Определи тоны';
      case StudyMode.writing:
        return 'Напиши иероглиф';
      case StudyMode.pronunciation:
        return 'Произнеси слово';
      case null:
        return _session.title;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final task = _task;
    return Scaffold(
      backgroundColor: palette.training,
      body: Focus(
        autofocus: true,
        onKeyEvent: _handleKey,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maximumWidth),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                child: task == null
                    ? _SessionSummary(
                        session: _session,
                        onContinue: _continueWith,
                      )
                    : _buildTask(task),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTask(StudyTask task) {
    return Column(
      children: [
        LessonHeader(title: _title, session: _session),
        const SizedBox(height: 12),
        Expanded(
          child: GestureDetector(
            onTap: _reveal,
            child: FlyingCard(
              flight: _flight,
              verdict: _verdict,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: KeyedSubtree(
                  key: ValueKey((_step, _showsExamples)),
                  child: _showsExamples
                      ? _LessonExamples(
                          task: task,
                          examples: _examples,
                          opened: _examplesOpened,
                        )
                      : _buildCard(task),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        LessonActions(
          verdict: _verdict,
          suggestion: _suggestion,
          showsExamples: _showsExamples,
          onSkip: _skip,
          onAnswer: _answer,
          onExamples: _examples.isEmpty ? null : _toggleExamples,
          onHint: _hint,
        ),
      ],
    );
  }

  Widget _buildCard(StudyTask task) {
    switch (task.mode) {
      case StudyMode.meaning:
        return LessonCardText(
          word: task.word,
          showsHanzi: true,
          showsGloss: _stage >= 1,
          showsPinyin: _stage >= 2,
        );
      case StudyMode.tones:
        return ToneCard(
          word: task.word,
          exercise: _tones!,
          onChoose: _chooseTone,
          onReturn: _returnToTone,
        );
      case StudyMode.writing:
        return WritingCard(
          word: task.word,
          exercise: _exercise!,
          onCompleted: () {
            setState(() {
              _suggestion = _exercise!.mistakes <= _exercise!.characters.length;
            });
            _speakAutomatically(task.word);
          },
        );
      case StudyMode.pronunciation:
        return _buildSpeaking(task.word);
    }
  }

  Widget _buildSpeaking(Word word) {
    final coach = ServicesScope.of(context).coach;
    if (coach == null) {
      return Column(
        children: [
          Expanded(
            child: LessonCardText(
              word: word,
              glossFirst: true,
              showsGloss: true,
              showsHanzi: _stage >= 1,
              showsPinyin: _stage >= 2,
            ),
          ),
          Text(
            'Проверка через микрофон есть в программе, в браузере её нет.',
            textAlign: TextAlign.center,
            style: AppText.muted(context),
          ),
          const SizedBox(height: 14),
        ],
      );
    }
    return SpeakingCard(
      word: word,
      coach: coach,
      stage: _stage,
      onHeard: (good) {
        setState(() {
          _suggestion = good;
        });
      },
    );
  }
}

class _LessonExamples extends StatelessWidget {
  const _LessonExamples({
    required this.task,
    required this.examples,
    required this.opened,
  });

  final StudyTask task;
  final List<WordExample> examples;
  final bool opened;

  ExampleMask get _mask {
    if (opened) {
      return ExampleMask.none;
    }
    switch (task.mode) {
      case StudyMode.meaning:
        return const ExampleMask(translation: true, pinyin: true);
      case StudyMode.tones:
        return const ExampleMask(pinyin: true);
      case StudyMode.writing:
        return const ExampleMask(word: true);
      case StudyMode.pronunciation:
        return const ExampleMask(word: true, pinyin: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: Column(
          children: [
            for (final example in examples)
              ExampleCard(example: example, word: task.word, mask: _mask),
          ],
        ),
      ),
    );
  }
}

class _SessionSummary extends StatelessWidget {
  const _SessionSummary({required this.session, required this.onContinue});

  final StudySession session;
  final void Function(LearningPlan plan) onContinue;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final today = controller.todayPlan();
    final next = today.isEmpty ? controller.extraPlan() : today;
    final goal = controller.settings.dailyGoal;
    return Center(
      child: Container(
        width: 480,
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 32),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PaperBoat(width: 140),
            const SizedBox(height: 24),
            Text('Урок пройден', style: AppText.display(context)),
            const SizedBox(height: 14),
            Text(
              'Пройдено: ${wordsCount(session.finishedWords)}. '
              'С ошибками: ${session.mistakes}.',
              textAlign: TextAlign.center,
              style: AppText.body(context),
            ),
            Text(
              'Новых за сегодня: ${controller.learnedToday}, '
              'цель на день: $goal.',
              textAlign: TextAlign.center,
              style: AppText.body(context),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PillButton(
                  label: 'Готово',
                  color: palette.accent,
                  foreground: palette.onAccent,
                  autofocus: true,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                if (!next.isEmpty) ...[
                  const SizedBox(width: 12),
                  PillButton(
                    label: 'Учить ещё',
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    onPressed: () {
                      onContinue(next);
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
