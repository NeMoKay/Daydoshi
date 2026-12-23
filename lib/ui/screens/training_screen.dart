import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/learning_plan.dart';
import '../../domain/progress_book.dart';
import '../../domain/study_session.dart';
import '../../domain/word.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/level_badge.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';
import '../widgets/word_details.dart';

Future<void> openTraining(
  BuildContext context, {
  required String title,
  required LearningPlan plan,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return TrainingScreen(
          session: StudySession(title: title, words: plan.allWords),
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

class _TrainingScreenState extends State<TrainingScreen> {
  late StudySession _session = widget.session;
  bool _revealed = false;
  bool _hinted = false;
  int _step = 0;

  void _reveal() {
    if (_session.isComplete) {
      return;
    }
    setState(() {
      _revealed = !_revealed;
    });
  }

  void _showHint() {
    setState(() {
      _hinted = true;
    });
  }

  void _nextCard() {
    setState(() {
      _revealed = false;
      _hinted = false;
      _step += 1;
    });
  }

  void _answer(StudyController controller, {required bool passed}) {
    if (!_revealed || _session.isComplete) {
      return;
    }
    controller.answer(_session, passed: passed);
    _nextCard();
  }

  void _markKnown(StudyController controller) {
    if (_session.isComplete) {
      return;
    }
    controller.markCurrentKnown(_session);
    _nextCard();
  }

  void _continueWith(LearningPlan plan) {
    setState(() {
      _session = StudySession(title: _session.title, words: plan.allWords);
      _revealed = false;
      _hinted = false;
      _step = 0;
    });
  }

  KeyEventResult _handleKey(StudyController controller, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    if (_session.isComplete) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.enter) {
      _reveal();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.digit1) {
      _answer(controller, passed: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.digit2) {
      _answer(controller, passed: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final word = _session.current;
    return Scaffold(
      backgroundColor: palette.training,
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          return _handleKey(controller, event);
        },
        child: SafeArea(
          child: Column(
            children: [
              _TrainingHeader(session: _session),
              Expanded(
                child: word == null
                    ? _SessionSummary(
                        session: _session,
                        onContinue: _continueWith,
                      )
                    : _buildCard(controller, word),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(StudyController controller, Word word) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 560,
                  maxHeight: 520,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _FlipCard(
                    key: ValueKey('$_step-${word.id}'),
                    revealed: _revealed,
                    front: _CardFront(
                      word: word,
                      status: controller.statusOf(word),
                      hinted: _hinted,
                    ),
                    back: _CardBack(word: word),
                    onTap: _reveal,
                  ),
                ),
              ),
            ),
          ),
        ),
        _TrainingActions(
          revealed: _revealed,
          hinted: _hinted,
          onReveal: _reveal,
          onHint: _showHint,
          onKnown: () {
            _markKnown(controller);
          },
          onAnswer: (passed) {
            _answer(controller, passed: passed);
          },
        ),
      ],
    );
  }
}

class _TrainingHeader extends StatelessWidget {
  const _TrainingHeader({required this.session});

  final StudySession session;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Row(
        children: [
          RoundIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Закончить урок',
            color: palette.surface,
            foreground: palette.text,
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.title, style: AppText.title(context)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: session.total == 0
                        ? 1
                        : session.finished / session.total,
                    minHeight: 8,
                    color: palette.accent,
                    backgroundColor: palette.isDaydoshi
                        ? palette.track
                        : palette.surface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Text(
            '${session.finished}/${session.total}',
            style: AppText.title(context),
          ),
        ],
      ),
    );
  }
}

class _FlipCard extends StatelessWidget {
  const _FlipCard({
    super.key,
    required this.revealed,
    required this.front,
    required this.back,
    required this.onTap,
  });

  final bool revealed;
  final Widget front;
  final Widget back;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: revealed ? 1 : 0),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        final showBack = value >= 0.5;
        final angle = showBack ? (value - 1) * pi : value * pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateY(angle),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(40),
              ),
              child: showBack ? back : front,
            ),
          ),
        );
      },
    );
  }
}

class _CardFront extends StatelessWidget {
  const _CardFront({
    required this.word,
    required this.status,
    required this.hinted,
  });

  final Word word;
  final WordStatus status;
  final bool hinted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          Row(
            children: [
              LevelBadge(level: word.level),
              const Spacer(),
              Text(
                status == WordStatus.learned ? 'повторение' : 'новое слово',
                style: AppText.muted(context),
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                child: Text(
                  word.hanzi,
                  style: AppText.hanzi(context, size: 132),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: Text(
              hinted ? word.pinyin : '',
              style: AppText.body(context).copyWith(fontSize: 24),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardBack extends StatelessWidget {
  const _CardBack({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Text(word.hanzi, style: AppText.hanzi(context, size: 72)),
            const SizedBox(height: 6),
            Text(
              word.pinyin,
              style: AppText.body(context).copyWith(fontSize: 24),
            ),
            const SizedBox(height: 14),
            Text(
              word.gloss,
              textAlign: TextAlign.center,
              style: AppText.title(context).copyWith(fontSize: 22),
            ),
            const SizedBox(height: 26),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(22),
              ),
              child: WordExample(word: word),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrainingActions extends StatelessWidget {
  const _TrainingActions({
    required this.revealed,
    required this.hinted,
    required this.onReveal,
    required this.onHint,
    required this.onKnown,
    required this.onAnswer,
  });

  final bool revealed;
  final bool hinted;
  final VoidCallback onReveal;
  final VoidCallback onHint;
  final VoidCallback onKnown;
  final void Function(bool passed) onAnswer;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          RoundIconButton(
            icon: Icons.done_all_rounded,
            tooltip: 'Уже знаю, больше не показывать',
            color: palette.surface,
            foreground: palette.text,
            size: 52,
            onPressed: onKnown,
          ),
          const SizedBox(width: 24),
          if (revealed) ...[
            RoundIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Не помню (1 или ←)',
              color: palette.wrong,
              foreground: palette.onWrong,
              size: 76,
              onPressed: () {
                onAnswer(false);
              },
            ),
            const SizedBox(width: 28),
            RoundIconButton(
              icon: Icons.check_rounded,
              tooltip: 'Помню (2 или →)',
              color: palette.right,
              foreground: palette.onRight,
              size: 76,
              onPressed: () {
                onAnswer(true);
              },
            ),
          ] else
            SizedBox(
              height: 76,
              width: 252,
              child: Center(
                child: PillButton(
                  label: 'Показать ответ',
                  color: palette.strong,
                  foreground: palette.onStrong,
                  onPressed: onReveal,
                ),
              ),
            ),
          const SizedBox(width: 24),
          RoundIconButton(
            icon: Icons.lightbulb_outline_rounded,
            tooltip: 'Подсказка: пиньинь',
            color: hinted ? palette.highlight : palette.surface,
            foreground: hinted ? palette.onHighlight : palette.text,
            size: 52,
            onPressed: revealed ? null : onHint,
          ),
        ],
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
              'Пройдено: ${wordsCount(session.finished)}. '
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
