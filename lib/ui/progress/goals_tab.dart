import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../day_names.dart';
import '../plural.dart';
import '../widgets/goal_stepper.dart';
import '../widgets/level_picker.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/progress_ring.dart';
import '../widgets/week_marks.dart';
import 'porthole.dart';
import 'progress_panel.dart';

class GoalsTab extends StatelessWidget {
  const GoalsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DayGoal(controller: controller),
        const SizedBox(height: 18),
        _LevelGoal(controller: controller),
      ],
    );
  }
}

class _DayGoal extends StatelessWidget {
  const _DayGoal({required this.controller});

  final StudyController controller;

  @override
  Widget build(BuildContext context) {
    final goal = controller.settings.dailyGoal;
    final learned = controller.learnedToday;
    return ProgressPanel(
      padding: const EdgeInsets.fromLTRB(34, 30, 34, 30),
      child: Row(
        children: [
          Semantics(
            label: 'Сегодня выучено $learned из $goal',
            excludeSemantics: true,
            child: Porthole(
              share: learned / goal,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Builder(
                    builder: (context) {
                      final ink = DefaultTextStyle.of(context).style.color;
                      return Column(
                        children: [
                          Text(
                            '$learned',
                            style: AppText.display(
                              context,
                              size: 50,
                            ).copyWith(height: 1.1, color: ink),
                          ),
                          Text(
                            'из $goal',
                            style: AppText.body(context)
                                .copyWith(height: 1.2, color: ink),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 44),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Цель на день: ${wordsCount(goal)}',
                  style: AppText.display(context, size: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  learned >= goal
                      ? 'На сегодня хватит, цель взята. '
                            'За год получится ${wordsCount(goal * 365)}.'
                      : 'За год получится ${wordsCount(goal * 365)}.',
                  style: AppText.body(context),
                ),
                const SizedBox(height: 20),
                GoalStepper(
                  goal: goal,
                  onChanged: (value) {
                    controller.changeSettings((current) {
                      return current.copyWith(dailyGoal: value);
                    });
                  },
                ),
                const SizedBox(height: 26),
                const SizedBox(width: 360, child: WeekMarks()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelGoal extends StatelessWidget {
  const _LevelGoal({required this.controller});

  final StudyController controller;

  String _forecast(int level) {
    final finish = controller.finishDay;
    if (finish == null) {
      return 'Все слова до HSK $level уже начаты, осталось их повторять.';
    }
    return 'По ${wordsCount(controller.settings.dailyGoal)} в день '
        'новые слова закончатся ${DayNames.withYear(finish)} года.';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final level = controller.settings.targetLevel;
    final progress = controller.levelProgress(level);
    return ProgressPanel(
      child: Row(
        children: [
          ProgressRing(
            value: progress.share,
            size: 112,
            thickness: 13,
            color: palette.highlight,
            child: Text(
              '${(progress.share * 100).floor()}%',
              style: AppText.title(context).copyWith(fontSize: 21),
            ),
          ),
          const SizedBox(width: 30),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Цель: HSK $level',
                  style: AppText.display(context, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  'Выучено ${progress.mastered} из ${progress.total}. '
                  '${_forecast(level)}',
                  style: AppText.body(context),
                ),
                const SizedBox(height: 16),
                LevelPicker(
                  levels: StudyController.levels,
                  selected: level,
                  onSelect: (value) {
                    controller.changeSettings((current) {
                      return current.copyWith(targetLevel: value);
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
