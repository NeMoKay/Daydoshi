import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/learning_plan.dart';
import '../../domain/study_settings.dart';
import '../../domain/word.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/goal_arc.dart';
import '../widgets/lesson_setup.dart';
import '../widgets/level_folders.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_title.dart';
import '../widgets/week_marks.dart';
import '../widgets/word_list_card.dart';
import 'training_screen.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({
    super.key,
    required this.onOpenProgress,
    required this.onOpenLibrary,
  });

  final VoidCallback onOpenProgress;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    return ColoredBox(
      color: palette.background,
      child: SingleChildScrollView(
        child: Column(
          children: [
            const _LessonHeader(),
            Transform.translate(
              offset: const Offset(0, -32),
              child: Container(
                width: double.infinity,
                alignment: Alignment.topCenter,
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: PageBody.maximumWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SectionTitle(
                          'Избранное',
                          trailing: SectionLink(
                            label: 'показать все',
                            onPressed: onOpenLibrary,
                          ),
                        ),
                        WordListGrid(
                          first: AddListCard(
                            label: 'Выбрать, что учить первым',
                            onPressed: onOpenLibrary,
                          ),
                          lists: controller.favouriteLists,
                          showsLevel: true,
                        ),
                        SectionTitle(
                          'Прогресс',
                          trailing: SectionLink(
                            label: 'подробнее',
                            onPressed: onOpenProgress,
                          ),
                        ),
                        _ProgressRow(onPressed: onOpenProgress),
                        const SectionTitle('Коллекции'),
                        const LevelFolders(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonHeader extends StatelessWidget {
  const _LessonHeader();

  String _title(StudyController controller, LearningPlan plan) {
    if (plan.isEmpty && controller.isTargetLevelComplete) {
      if (controller.settings.targetLevel < StudySettings.highestLevel) {
        return 'Перейдём на следующий уровень?';
      }
      return 'Все слова HSK 1–4 выучены!';
    }
    if (plan.isEmpty) {
      return 'Цель на сегодня выполнена!';
    }
    if (controller.totalAnswers == 0) {
      return 'Начнём первый урок?';
    }
    return 'Продолжим учить HSK\u00a0${controller.settings.targetLevel}?';
  }

  String _description(StudyController controller, LearningPlan plan) {
    if (!plan.isEmpty) {
      return 'Слов для повторения: ${plan.repeatWords.length}. '
          'Новых слов: ${plan.newWords.length}.';
    }
    if (controller.isTargetLevelComplete) {
      return 'Уровень HSK ${controller.settings.targetLevel} '
          'пройден полностью.';
    }
    return 'Новых слов за сегодня: ${controller.learnedToday}. '
        'Повторять пока нечего.';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final today = controller.todayPlan();
    final next = today.isEmpty ? controller.extraPlan() : today;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 62),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.header, palette.headerEnd],
        ),
      ),
      child: Column(
        children: [
          const _HeaderBar(),
          const SizedBox(height: 6),
          Text(
            _title(controller, today),
            textAlign: TextAlign.center,
            style: AppText.display(
              context,
              size: 31,
            ).copyWith(color: palette.onHeader),
          ),
          const SizedBox(height: 10),
          Text(
            _description(controller, today),
            textAlign: TextAlign.center,
            style: AppText.body(context).copyWith(color: palette.onHeader),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: SizedBox(
              height: 230,
              child: _CardFan(words: next.words.take(5).toList()),
            ),
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: _StartButton(today: today, next: next),
          ),
        ],
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      children: [
        Text(
          'daydoshi',
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontSize: 21,
            fontWeight: FontWeight.w600,
            color: palette.onHeader,
          ),
        ),
        const Spacer(),
        RoundIconButton(
          icon: AppIcons.lightbulb,
          tooltip: 'Клавиши в уроке',
          color: palette.surface,
          foreground: palette.text,
          onPressed: () {
            showLessonHelp(context);
          },
        ),
        const SizedBox(width: 10),
        RoundIconButton(
          icon: AppIcons.slidersHorizontal,
          tooltip: 'Что входит в урок',
          color: palette.surface,
          foreground: palette.text,
          onPressed: () {
            showLessonSetup(context);
          },
        ),
      ],
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.today, required this.next});

  final LearningPlan today;
  final LearningPlan next;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    final canRaiseLevel =
        controller.isTargetLevelComplete &&
        today.isEmpty &&
        settings.targetLevel < StudySettings.highestLevel;
    if (canRaiseLevel) {
      return _WideButton(
        label: 'Перейти к HSK ${settings.targetLevel + 1}',
        onPressed: () {
          controller.changeSettings((current) {
            return current.copyWith(targetLevel: settings.targetLevel + 1);
          });
        },
      );
    }
    if (next.isEmpty) {
      return const SizedBox(height: 62);
    }
    return _WideButton(
      label: today.isEmpty ? 'Учить ещё' : 'Начать урок',
      onPressed: () {
        openTraining(context, title: 'Урок', plan: next);
      },
    );
  }
}

class _WideButton extends StatelessWidget {
  const _WideButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = palette.isDaydoshi ? palette.highlight : palette.accent;
    final foreground = palette.isDaydoshi
        ? palette.onHighlight
        : palette.onAccent;
    return Pressable(
      color: color,
      radius: 24,
      padding: const EdgeInsets.symmetric(vertical: 19),
      onPressed: onPressed,
      child: Center(
        child: Text(
          label,
          style: AppText.title(context).copyWith(color: foreground),
        ),
      ),
    );
  }
}

class _CardFan extends StatelessWidget {
  const _CardFan({required this.words});

  static const List<Offset> _positions = [
    Offset(-0.98, -0.30),
    Offset(-0.52, -0.86),
    Offset(0.50, -0.94),
    Offset(0.98, -0.12),
    Offset(-0.70, 0.90),
  ];
  static const List<double> _angles = [-0.16, 0.07, -0.05, 0.13, 0.09];

  final List<Word> words;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var index = 0; index < words.length; index += 1)
            Align(
              alignment: Alignment(_positions[index].dx, _positions[index].dy),
              child: Transform.rotate(
                angle: _angles[index],
                child: _FanCard(
                  word: words[index],
                  color: palette.wordCards[index],
                ),
              ),
            ),
          const Align(
            alignment: Alignment(0.08, 0.92),
            child: PaperBoat(width: 176),
          ),
        ],
      ),
    );
  }
}

class _FanCard extends StatelessWidget {
  const _FanCard({required this.word, required this.color});

  final Word word;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final foreground = Palette.of(context).textOn(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            word.hanzi,
            style: AppText.hanzi(context, size: 38).copyWith(color: foreground),
          ),
          Text(
            word.pinyin,
            style: AppText.pinyin(
              context,
              size: 14,
            ).copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final goal = controller.settings.dailyGoal;
    final learned = controller.learnedToday;
    final repeats = controller.todayPlan().repeatWords.length;
    final level = controller.levelProgress(controller.settings.targetLevel);
    return SizedBox(
      height: 216,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 13,
            child: _ProgressCard(
              title: 'цель на день',
              onPressed: onPressed,
              child: Column(
                children: [
                  GoalArc(
                    share: learned / goal,
                    width: 142,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$learned',
                          style: AppText.display(context, size: 30),
                        ),
                        Text('из $goal', style: AppText.muted(context)),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const WeekMarks(size: 24),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 10,
            child: _ProgressCard(
              title: 'нужно повторить',
              onPressed: onPressed,
              child: Center(
                child: FittedBox(
                  child: Text(
                    '$repeats',
                    style: AppText.display(context, size: 84),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 10,
            child: _ProgressCard(
              title: 'цель HSK ${level.level}',
              onPressed: onPressed,
              child: Center(
                child: ProgressRing(
                  value: level.share,
                  size: 128,
                  thickness: 13,
                  showsBead: true,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${level.mastered}',
                        style: AppText.display(context, size: 26),
                      ),
                      Text('из ${level.total}', style: AppText.muted(context)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.onPressed,
    required this.child,
  });

  final String title;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      color: Palette.of(context).surface,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppText.body(context)),
          const SizedBox(height: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}
