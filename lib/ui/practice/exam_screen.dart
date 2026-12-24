import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/study_controller.dart';
import '../../domain/practice/mock_exam.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/word.dart';
import '../screens/training_screen.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/dialogs.dart';
import '../widgets/hanzi_tiles.dart';
import '../widgets/pressable.dart';
import '../widgets/word_list_card.dart';
import '../widgets/word_wrap.dart';
import 'gap_screen.dart';
import 'listening_buttons.dart';
import 'new_seals.dart';
import 'phrase_board.dart';
import 'practice_summary.dart';
import 'trainer_frame.dart';

Future<void> openExam(BuildContext context, {required int level}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return ExamScreen(level: level);
      },
    ),
  );
}

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.level});

  final int level;

  @override
  State<ExamScreen> createState() {
    return _ExamScreenState();
  }
}

class _ExamScreenState extends State<ExamScreen> {
  static final List<LogicalKeyboardKey> _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
  ];

  MockExam? _exam;
  Timer? _timer;
  Duration _left = MockExam.timeLimit;
  int _index = 0;
  bool _finished = false;

  ExamQuestion get _question {
    return _exam!.questions[_index];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_exam == null) {
      _begin();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _begin() {
    _exam = StudyScope.of(context).practice.exam(widget.level);
    _left = MockExam.timeLimit;
    _index = 0;
    _finished = false;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _left -= const Duration(seconds: 1);
      });
      if (_left <= Duration.zero) {
        _finish();
      }
    });
    _speakWhenShown();
  }

  void _speakWhenShown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_finished && _question.part.isListening) {
        _speak();
      }
    });
  }

  String? get _asset {
    final question = _question;
    if (question.part == ExamPart.wordByEar) {
      return SpeechAssets.word(question.word!);
    }
    if (question.part == ExamPart.phraseByEar) {
      return SpeechAssets.example(question.example!);
    }
    return null;
  }

  void _speak() {
    final asset = _asset;
    if (asset != null) {
      ServicesScope.of(context).speaker.play(asset);
    }
  }

  void _choose(int option) {
    setState(() {
      _question.chosen = option;
    });
  }

  void _show(int index) {
    setState(() {
      _index = index;
    });
    _speakWhenShown();
  }

  Future<void> _next() async {
    final exam = _exam!;
    if (_index + 1 < exam.questions.length) {
      _show(_index + 1);
      return;
    }
    final skipped = exam.questions.length - exam.answered;
    if (skipped == 0) {
      _finish();
      return;
    }
    final confirmed = await confirmAction(
      context,
      title: 'Закончить экзамен?',
      description: 'Вопросов без ответа: $skipped. Они засчитаются как ошибки.',
      action: 'Закончить',
    );
    if (confirmed && mounted) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) {
      return;
    }
    _timer?.cancel();
    final exam = _exam!;
    ServicesScope.of(context).speaker.stop();
    StudyScope.of(context).recordPractice(
      PracticeKind.exam,
      topic: StudyController.examTopic(exam.level, exam.score),
      passed: exam.isPassed,
    );
    setState(() {
      _finished = true;
    });
  }

  bool _handleKey(LogicalKeyboardKey key) {
    final question = _question;
    final option = _keys.indexOf(key);
    if (option >= 0 && question.phrase == null) {
      _choose(option);
      return true;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      _next();
      return true;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _speak();
      return true;
    }
    if (key == LogicalKeyboardKey.backspace && question.phrase != null) {
      setState(question.phrase!.takeLast);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final exam = _exam!;
    if (_finished) {
      return Scaffold(
        body: _ExamResult(
          exam: exam,
          spent: MockExam.timeLimit - _left,
          onAgain: () {
            setState(_begin);
          },
        ),
      );
    }
    final last = _index + 1 == exam.questions.length;
    return Scaffold(
      body: TrainerFrame(
        title: 'Пробный HSK ${widget.level}',
        position: _index + 1,
        total: exam.questions.length,
        passed: _index,
        step: _index,
        width: 820,
        onKey: _handleKey,
        note: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: _ExamClock(left: _left, part: _question.part),
        ),
        card: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 22),
            child: _ExamQuestionView(
              level: widget.level,
              question: _question,
              asset: _asset,
              onChoose: _choose,
              onChanged: () {
                setState(() {});
              },
            ),
          ),
        ),
        controls: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RoundIconButton(
              icon: AppIcons.arrowLeft,
              tooltip: 'Прошлый вопрос',
              color: palette.surface,
              foreground: palette.text,
              size: 52,
              onPressed: _index == 0
                  ? null
                  : () {
                      _show(_index - 1);
                    },
            ),
            const SizedBox(width: 14),
            PillButton(
              label: last ? 'Закончить' : 'Дальше',
              color: _question.isAnswered ? palette.strong : palette.surface,
              foreground: _question.isAnswered
                  ? palette.onStrong
                  : palette.text,
              onPressed: _next,
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamClock extends StatelessWidget {
  const _ExamClock({required this.left, required this.part});

  static const Duration _hurry = Duration(minutes: 1);

  final Duration left;
  final ExamPart part;

  String get _time {
    final seconds = left.inSeconds.clamp(0, MockExam.timeLimit.inSeconds);
    final rest = '${seconds % 60}'.padLeft(2, '0');
    return '${seconds ~/ 60}:$rest';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final hurries = left < _hurry;
    final style = AppText.body(context).copyWith(
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: hurries ? palette.onWrong : palette.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return PaperSheet(
      radius: 20,
      depth: PaperDepth.low,
      color: hurries ? palette.wrong : palette.surface,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(part.title, style: style),
          const SizedBox(width: 18),
          Text(_time, style: style),
        ],
      ),
    );
  }
}

class _ExamQuestionView extends StatelessWidget {
  const _ExamQuestionView({
    required this.level,
    required this.question,
    required this.asset,
    required this.onChoose,
    required this.onChanged,
  });

  static const int _lastPinyinLevel = 2;

  final int level;
  final ExamQuestion question;
  final String? asset;
  final ValueChanged<int> onChoose;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final phrase = question.phrase;
    final gap = question.gap;
    final asset = this.asset;
    if (phrase != null) {
      return Column(
        children: [
          Text(
            phrase.example.translation,
            textAlign: TextAlign.center,
            style: AppText.heading(context, size: 23),
          ),
          const SizedBox(height: 22),
          PhraseBoard(
            exercise: phrase,
            checked: false,
            showsPinyin: level <= _lastPinyinLevel,
            onPlace: (index) {
              phrase.place(index);
              onChanged();
            },
            onTakeBack: (index) {
              phrase.takeBack(index);
              onChanged();
            },
          ),
        ],
      );
    }
    if (gap != null) {
      final chosen = question.chosen;
      return Column(
        children: [
          GapSentence(
            exercise: gap,
            chosen: chosen == null ? null : question.options[chosen],
            reveals: false,
          ),
          const SizedBox(height: 12),
          Text(gap.example.translation, style: AppText.body(context)),
          const SizedBox(height: 26),
          GapOptions(
            exercise: gap,
            chosen: chosen == null ? null : question.options[chosen],
            reveals: false,
            onChoose: (word) {
              onChoose(gap.options.indexOf(word));
            },
          ),
        ],
      );
    }
    return Column(
      children: [
        if (asset != null)
          ListeningButtons(asset: asset, size: 84)
        else
          HanziTiles(word: question.word!, cell: 104),
        const SizedBox(height: 14),
        Text(
          question.part == ExamPart.phraseByEar
              ? 'Что сказали?'
              : 'Что значит это слово?',
          style: AppText.heading(context, size: 20),
        ),
        const SizedBox(height: 18),
        _ExamOptions(question: question, onChoose: onChoose),
      ],
    );
  }
}

class _ExamOptions extends StatelessWidget {
  const _ExamOptions({required this.question, required this.onChoose});

  static const int _columns = 2;
  static const double _gap = 12;

  final ExamQuestion question;
  final ValueChanged<int> onChoose;

  @override
  Widget build(BuildContext context) {
    final count = question.options.length;
    return Column(
      spacing: _gap,
      children: [
        for (var start = 0; start < count; start += _columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                for (var index = start; index < start + _columns; index += 1)
                  Expanded(
                    child: index < count ? _option(index) : const SizedBox(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _option(int index) {
    return _ExamOption(
      number: index + 1,
      text: question.options[index],
      chosen: question.chosen == index,
      onPressed: () {
        onChoose(index);
      },
    );
  }
}

class _ExamOption extends StatelessWidget {
  const _ExamOption({
    required this.number,
    required this.text,
    required this.chosen,
    required this.onPressed,
  });

  final int number;
  final String text;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ink = chosen ? palette.onHighlight : palette.text;
    return Pressable(
      semanticLabel: text,
      selected: chosen,
      color: chosen ? palette.highlight : palette.surface,
      radius: 20,
      depth: PaperDepth.low,
      onPressed: onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      child: ExcludeSemantics(
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$number',
                style: AppText.muted(context).copyWith(color: ink),
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: AppText.body(context).copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamResult extends StatelessWidget {
  const _ExamResult({
    required this.exam,
    required this.spent,
    required this.onAgain,
  });

  final MockExam exam;
  final Duration spent;
  final VoidCallback onAgain;

  String get _time {
    final seconds = '${spent.inSeconds % 60} с';
    if (spent.inMinutes == 0) {
      return seconds;
    }
    return '${spent.inMinutes} мин $seconds';
  }

  List<Word> _missed(StudyController controller) {
    return [
      for (final question in exam.mistakes)
        ?question.word ?? controller.wordById(question.example!.wordId),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final missed = _missed(controller);
    final plan = controller.planFor(missed);
    return SummaryScene(
      seal: exam.isPassed ? '及第' : null,
      celebrates: exam.isPassed,
      words: missed,
      actions: [
        if (!plan.isEmpty)
          PillButton(
            label: 'Повторить ошибки',
            color: palette.accent,
            foreground: palette.onAccent,
            onPressed: () {
              openTraining(context, title: 'Ошибки экзамена', plan: plan);
            },
          ),
        PillButton(
          label: 'Ещё раз',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: onAgain,
        ),
        PillButton(
          label: 'Готово',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
      children: [
        Text(
          exam.isPassed ? 'Экзамен сдан' : 'Пока не сдан',
          style: AppText.display(context, size: 36),
        ),
        const SizedBox(height: 12),
        Text(
          '${exam.score} из 100 за $_time. '
          'Проходной балл: ${MockExam.passMark}.',
          style: AppText.title(context),
        ),
        const SizedBox(height: 18),
        for (final result in exam.results)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        result.part.title,
                        style: AppText.body(context),
                      ),
                    ),
                    Text(
                      '${result.right} из ${result.total}',
                      style: AppText.body(context),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                PaperBar(
                  value: result.right / result.total,
                  color: palette.accent,
                  thickness: 8,
                ),
              ],
            ),
          ),
        if (missed.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Стоит повторить', style: AppText.heading(context, size: 17)),
          const SizedBox(height: 10),
          WordWrap(words: missed),
        ],
        const NewSeals(),
      ],
    );
  }
}
