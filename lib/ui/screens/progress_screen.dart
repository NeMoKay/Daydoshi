import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/calendar_day.dart';
import '../../domain/study_settings.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/bounty_poster.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_title.dart';
import '../widgets/voyage_map.dart';
import 'training_screen.dart';
import 'word_list_screen.dart';

enum ProgressTab {
  statistics('Статистика'),
  goals('Цели'),
  levels('HSK 3.0');

  const ProgressTab(this.title);

  final String title;
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() {
    return _ProgressScreenState();
  }
}

class _ProgressScreenState extends State<ProgressScreen> {
  ProgressTab _tab = ProgressTab.goals;

  Widget _content() {
    switch (_tab) {
      case ProgressTab.statistics:
        return const _StatisticsTab();
      case ProgressTab.goals:
        return const _GoalsTab();
      case ProgressTab.levels:
        return const _LevelsTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final tab in ProgressTab.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoicePill(
                  label: tab.title,
                  selected: tab == _tab,
                  onPressed: () {
                    setState(() {
                      _tab = tab;
                    });
                  },
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        _content(),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Palette.of(context).surface,
        borderRadius: BorderRadius.circular(36),
      ),
      child: child,
    );
  }
}

class _StatisticsTab extends StatelessWidget {
  const _StatisticsTab();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final answers = controller.totalAnswers;
    final accuracy = answers == 0
        ? 'нет ответов'
        : '${(controller.totalPassed * 100 / answers).round()}%';
    final rows = _Panel(
      child: Column(
        children: [
          _StatisticRow(
            title: 'Выучено в Daydoshi',
            value: wordsCount(controller.learnedHere),
          ),
          _StatisticRow(
            title: 'Всего знаю из HSK 1–4',
            value: wordsCount(controller.masteredTotal),
          ),
          _StatisticRow(
            title: 'Занимаюсь подряд',
            value: plural(controller.streak, 'день', 'дня', 'дней'),
          ),
          _StatisticRow(
            title: 'Ответов на карточки',
            value: groupedNumber(answers),
          ),
          _StatisticRow(title: 'Верных ответов', value: accuracy, last: true),
        ],
      ),
    );
    if (!palette.isDaydoshi) {
      return rows;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BountyPoster(learnedWords: controller.learnedHere),
        const SizedBox(width: 24),
        Expanded(child: rows),
      ],
    );
  }
}

class _StatisticRow extends StatelessWidget {
  const _StatisticRow({
    required this.title,
    required this.value,
    this.last = false,
  });

  final String title;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: Palette.of(context).track)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.body(context))),
          Text(value, style: AppText.title(context).copyWith(fontSize: 20)),
        ],
      ),
    );
  }
}

class _GoalsTab extends StatelessWidget {
  const _GoalsTab();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final settings = controller.settings;
    final goal = settings.dailyGoal;
    final learned = controller.learnedToday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          child: Row(
            children: [
              ProgressRing(
                value: learned / goal,
                size: 210,
                thickness: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$learned', style: AppText.display(context, size: 46)),
                    Text('из $goal', style: AppText.muted(context)),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Цель на день: ${wordsCount(goal)}',
                      style: AppText.display(context, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'За год получится ${wordsCount(goal * 365)}.',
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
                    const _WeekRow(),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _Panel(
          child: _TargetLevelPanel(
            progress: controller.levelProgress(settings.targetLevel),
            onSelect: (level) {
              controller.changeSettings((current) {
                return current.copyWith(targetLevel: level);
              });
            },
            color: palette.highlight,
          ),
        ),
      ],
    );
  }
}

class _TargetLevelPanel extends StatelessWidget {
  const _TargetLevelPanel({
    required this.progress,
    required this.onSelect,
    required this.color,
  });

  final LevelProgress progress;
  final ValueChanged<int> onSelect;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percent = (progress.share * 100).floor();
    return Row(
      children: [
        ProgressRing(
          value: progress.share,
          size: 96,
          color: color,
          child: Text('$percent%', style: AppText.title(context)),
        ),
        const SizedBox(width: 28),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Цель: HSK ${progress.level}',
                style: AppText.display(context, size: 20),
              ),
              const SizedBox(height: 4),
              Text(
                'Выучено ${progress.mastered} из ${progress.total}. '
                'Новые слова берутся до этого уровня.',
                style: AppText.muted(context),
              ),
              const SizedBox(height: 14),
              LevelPicker(
                levels: StudyController.levels,
                selected: progress.level,
                onSelect: onSelect,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LevelPicker extends StatelessWidget {
  const LevelPicker({
    super.key,
    required this.levels,
    required this.selected,
    required this.onSelect,
    this.zeroLabel = 'С нуля',
  });

  final List<int> levels;
  final int selected;
  final ValueChanged<int> onSelect;
  final String zeroLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final level in levels)
          ChoicePill(
            label: level == 0 ? zeroLabel : 'HSK $level',
            selected: level == selected,
            onPressed: () {
              onSelect(level);
            },
          ),
      ],
    );
  }
}

class GoalStepper extends StatelessWidget {
  const GoalStepper({super.key, required this.goal, required this.onChanged});

  final int goal;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundIconButton(
          icon: Icons.remove_rounded,
          tooltip: 'Меньше слов в день',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: goal <= StudySettings.minimumGoal
              ? null
              : () {
                  onChanged(goal - 1);
                },
        ),
        SizedBox(
          width: 64,
          child: Text(
            '$goal',
            textAlign: TextAlign.center,
            style: AppText.title(context).copyWith(fontSize: 22),
          ),
        ),
        RoundIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Больше слов в день',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: goal >= StudySettings.maximumGoal
              ? null
              : () {
                  onChanged(goal + 1);
                },
        ),
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow();

  static const List<String> _names = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final today = controller.today;
    final monday = today.plusDays(1 - today.weekday);
    return Row(
      children: [
        for (var index = 0; index < _names.length; index += 1)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: _WeekDay(
              name: _names[index],
              day: monday.plusDays(index),
              today: today,
            ),
          ),
      ],
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.name, required this.day, required this.today});

  final String name;
  final CalendarDay day;
  final CalendarDay today;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final activity = StudyScope.of(context).activityOn(day);
    final active = activity.answers > 0;
    final isToday = day == today;
    return Semantics(
      label: active ? '$name, были занятия' : '$name, занятий нет',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? palette.accent : palette.surfaceMuted,
              border: isToday
                  ? Border.all(color: palette.text, width: 2)
                  : null,
            ),
            child: active
                ? Icon(Icons.check_rounded, size: 20, color: palette.onAccent)
                : null,
          ),
          const SizedBox(height: 6),
          Text(name, style: AppText.muted(context)),
        ],
      ),
    );
  }
}

class _LevelsTab extends StatefulWidget {
  const _LevelsTab();

  @override
  State<_LevelsTab> createState() {
    return _LevelsTabState();
  }
}

class _LevelsTabState extends State<_LevelsTab> {
  int? _level;

  void _select(int level) {
    setState(() {
      _level = level;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final level = _level ?? controller.settings.targetLevel;
    final progress = controller.levelProgress(level);
    final list = controller.levelList(level);
    final plan = controller.listPlan(list);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (palette.isDaydoshi)
          VoyageMap(selectedLevel: level, onSelect: _select)
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final option in StudyController.levels)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: _LevelRing(
                    progress: controller.levelProgress(option),
                    selected: option == level,
                    onPressed: () {
                      _select(option);
                    },
                  ),
                ),
            ],
          ),
        const SizedBox(height: 18),
        _Panel(
          child: Row(
            children: [
              ProgressRing(
                value: progress.share,
                size: 210,
                thickness: 20,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${progress.mastered}',
                      style: AppText.display(context, size: 40),
                    ),
                    Text('из ${progress.total}', style: AppText.muted(context)),
                  ],
                ),
              ),
              const SizedBox(width: 40),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('HSK $level', style: AppText.display(context)),
                    const SizedBox(height: 8),
                    Text(
                      'Официальный список HSK 3.0 этого уровня: '
                      '${wordsCount(progress.total)}.',
                      style: AppText.body(context),
                    ),
                    const SizedBox(height: 22),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (!plan.isEmpty)
                          PillButton(
                            label: 'Учить слова HSK $level',
                            icon: Icons.bolt_rounded,
                            color: palette.accent,
                            foreground: palette.onAccent,
                            onPressed: () {
                              openTraining(
                                context,
                                title: 'HSK $level',
                                plan: plan,
                              );
                            },
                          ),
                        PillButton(
                          label: 'Список слов',
                          color: palette.surfaceMuted,
                          foreground: palette.text,
                          onPressed: () {
                            openWordList(context, list);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LevelRing extends StatelessWidget {
  const _LevelRing({
    required this.progress,
    required this.selected,
    required this.onPressed,
  });

  final LevelProgress progress;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      onPressed: onPressed,
      color: selected ? palette.surface : palette.background,
      selected: selected,
      semanticLabel:
          'HSK ${progress.level}, '
          '${(progress.share * 100).floor()} процентов',
      padding: const EdgeInsets.all(16),
      child: ExcludeSemantics(
        child: Column(
          children: [
            ProgressRing(
              value: progress.share,
              size: 66,
              thickness: 7,
              child: Text('${progress.level}', style: AppText.title(context)),
            ),
            const SizedBox(height: 8),
            Text(
              '${(progress.share * 100).floor()}%',
              style: AppText.muted(context),
            ),
          ],
        ),
      ),
    );
  }
}
