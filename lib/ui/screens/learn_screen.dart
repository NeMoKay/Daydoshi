import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/learning_plan.dart';
import '../../domain/study_settings.dart';
import '../../domain/word.dart';
import '../plural.dart';
import '../scene/sea_look.dart';
import '../scene/sea_scene.dart';
import '../scene/water_fill.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/duo_icon.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/lesson_setup.dart';
import '../widgets/level_folders.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_title.dart';
import '../widgets/sun_button.dart';
import '../widgets/week_marks.dart';
import '../widgets/word_details.dart';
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
            const _Voyage(),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PageBody.maximumWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 6, 28, 48),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TodayRow(onPressed: onOpenProgress),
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
                      const SectionTitle('Коллекции'),
                      const LevelFolders(),
                      const SectionTitle('По интересам'),
                      const ThemeFolders(),
                    ],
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

class _Voyage extends StatelessWidget {
  const _Voyage();

  static const double _textWidth = 470;
  static const double _shortest = 392;
  static const double _tallest = 500;

  String _title(StudyController controller, LearningPlan plan) {
    if (plan.isEmpty && controller.isTargetLevelComplete) {
      if (controller.settings.targetLevel < StudySettings.highestLevel) {
        return 'Перейдём на следующий уровень?';
      }
      return 'Все слова HSK 1–${StudySettings.highestLevel} выучены!';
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
    final look = SeaLook.of(palette, controller.now);
    final height = (MediaQuery.sizeOf(context).height * 0.58)
        .clamp(_shortest, _tallest)
        .toDouble();
    return SeaScene(
      height: height,
      look: look,
      ground: palette.background,
      textWidth: _textWidth,
      words: next.words.take(5).toList(),
      onWord: (word) {
        showWordDialog(context, word);
      },
      child: Stack(
        children: [
          Positioned(
            left: 28,
            right: 28,
            top: 22,
            child: _HeaderBar(look: look),
          ),
          Positioned(
            left: 40,
            top: 84,
            bottom: 78,
            width: 412,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title(controller, today),
                  style: AppText.display(
                    context,
                    size: 46,
                  ).copyWith(color: look.onSky, height: 1.06),
                ),
                const SizedBox(height: 14),
                Text(
                  _description(controller, today),
                  style: AppText.title(context).copyWith(color: look.onSky),
                ),
                const SizedBox(height: 24),
                _StartButton(today: today, next: next),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({required this.look});

  final SeaLook look;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final streak = StudyScope.of(context).streak;
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            'shilao',
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 22,
              color: look.onSky,
            ),
          ),
        ),
        const SizedBox(width: 16),
        if (streak > 0) _StreakMark(days: streak),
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

class _StreakMark extends StatelessWidget {
  const _StreakMark({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return PaperSheet(
      radius: 18,
      depth: PaperDepth.low,
      padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
      child: Row(
        children: [
          DuoIcon(
            DuoIcons.flame,
            size: 20,
            color: palette.seal,
            fill: palette.highlight,
          ),
          const SizedBox(width: 6),
          Text(
            '${plural(days, 'день', 'дня', 'дней')} подряд',
            style: AppText.muted(context)
                .copyWith(color: palette.text, fontWeight: FontWeight.w500),
          ),
        ],
      ),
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
      return SunButton(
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
    return SunButton(
      label: today.isEmpty ? 'Учить ещё' : 'Начать урок',
      onPressed: () {
        openTraining(context, title: 'Урок', plan: next);
      },
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 212,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 14, child: _GoalCard(onPressed: onPressed)),
          const SizedBox(width: 16),
          Expanded(flex: 10, child: _RepeatCard(onPressed: onPressed)),
          const SizedBox(width: 16),
          Expanded(flex: 10, child: _LevelCard(onPressed: onPressed)),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final goal = controller.settings.dailyGoal;
    final learned = controller.learnedToday;
    return _TodayCard(
      title: 'цель на день',
      color: palette.surface,
      foreground: palette.text,
      onPressed: onPressed,
      backdrop: WaterFill(
        share: learned / goal,
        color: palette.isDaydoshi
            ? const Color(0xFFB01C28)
            : const Color(0xFF8CE5CB),
        deep: palette.isDaydoshi
            ? const Color(0xFF5E0E19)
            : const Color(0xFF45CDA6),
        boat: BoatColors.of(palette),
        boatWidth: 92,
        boatPlace: 0.72,
        lowest: 0.62,
        highest: 0.38,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$learned', style: AppText.display(context, size: 62)),
              const SizedBox(width: 10),
              Text('из $goal', style: AppText.title(context)),
            ],
          ),
          const Spacer(),
          const WeekMarks(size: 26, onWater: true),
        ],
      ),
    );
  }
}

class _RepeatCard extends StatelessWidget {
  const _RepeatCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(1);
    final words = StudyScope.of(context).todayPlan().repeatWords;
    return _TodayCard(
      title: 'нужно повторить',
      color: paper.pocket,
      foreground: paper.onPocket,
      onPressed: onPressed,
      backdrop: _WordFan(words: words.take(3).toList()),
      child: Align(
        alignment: Alignment.topLeft,
        child: Text(
          '${words.length}',
          style: AppText.display(
            context,
            size: 62,
          ).copyWith(color: paper.onPocket),
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final level = controller.levelProgress(controller.settings.targetLevel);
    final paper = palette.paper(palette.isDaydoshi ? 2 : 3);
    return _TodayCard(
      title: 'цель HSK ${level.level}',
      color: paper.pocket,
      foreground: paper.onPocket,
      onPressed: onPressed,
      child: Center(
        child: ProgressRing(
          value: level.share,
          size: 132,
          thickness: 13,
          color: paper.onPocket,
          trackColor: paper.onPocket.withValues(alpha: 0.16),
          carriesBoat: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${level.mastered}',
                style: AppText.display(
                  context,
                  size: 30,
                ).copyWith(color: paper.onPocket),
              ),
              Text(
                'из ${level.total}',
                style: AppText.muted(context).copyWith(color: paper.onPocket),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayCard extends StatelessWidget {
  const _TodayCard({
    required this.title,
    required this.color,
    required this.foreground,
    required this.onPressed,
    required this.child,
    this.backdrop,
  });

  final String title;
  final Color color;
  final Color foreground;
  final VoidCallback onPressed;
  final Widget child;
  final Widget? backdrop;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      color: color,
      radius: 30,
      depth: PaperDepth.card,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ?backdrop,
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppText.body(context)
                      .copyWith(color: foreground, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WordFan extends StatelessWidget {
  const _WordFan({required this.words});

  static const double _width = 250;
  static const List<double> _angles = [0.20, 0.02, -0.17];
  static const List<Offset> _places = [
    Offset(18, 24),
    Offset(62, 15),
    Offset(108, 26),
  ];

  final List<Word> words;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, limits) {
        return Transform.scale(
          scale: min(1, limits.maxWidth / _width),
          alignment: Alignment.bottomRight,
          child: _cards(context),
        );
      },
    );
  }

  Widget _cards(BuildContext context) {
    final palette = Palette.of(context);
    return ExcludeSemantics(
      child: Stack(
        children: [
          for (var index = words.length - 1; index >= 0; index -= 1)
            Positioned(
              right: _places[index].dx,
              bottom: _places[index].dy,
              child: Transform.rotate(
                angle: _angles[index],
                child: Container(
                  width: 66,
                  height: 92,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFDF7),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: PaperShadow.of(palette, PaperDepth.card),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      children: [
                        for (final sign in words[index].hanzi.characters)
                          Text(
                            sign,
                            style: AppText.hanzi(context, size: 36).copyWith(
                              height: 1.08,
                              color: const Color(0xFF2A1210),
                            ),
                          ),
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
