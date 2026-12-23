import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/learning_plan.dart';
import '../../domain/study_settings.dart';
import '../../domain/word.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';
import '../widgets/progress_ring.dart';
import '../widgets/section_title.dart';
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
    final controller = StudyScope.of(context);
    final level = controller.settings.targetLevel;
    final favourites = controller.favouriteLists;
    final topics = controller
        .topicLists(level)
        .where((list) {
          return controller.masteredIn(list) < list.words.length;
        })
        .take(4)
        .toList();
    return PageBody(
      children: [
        const _LessonHeader(),
        SectionTitle(
          'Избранное',
          trailing: favourites.isEmpty
              ? null
              : _TextLink(label: 'Все списки', onPressed: onOpenLibrary),
        ),
        if (favourites.isEmpty)
          _AddFavouriteCard(onPressed: onOpenLibrary)
        else
          WordListGrid(lists: favourites, showLevel: true),
        const SectionTitle('Прогресс'),
        _ProgressRow(onPressed: onOpenProgress),
        if (topics.isNotEmpty) ...[
          SectionTitle(
            'Темы HSK $level',
            trailing: _TextLink(label: 'Все списки', onPressed: onOpenLibrary),
          ),
          WordListGrid(lists: topics),
        ],
      ],
    );
  }
}

class _TextLink extends StatelessWidget {
  const _TextLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      onPressed: onPressed,
      color: palette.background,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Text(
        label,
        style: AppText.muted(context).copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LessonHeader extends StatelessWidget {
  const _LessonHeader();

  String _title(StudyController controller, LearningPlan plan) {
    if (controller.isTargetLevelComplete && plan.repeats.isEmpty) {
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
    if (plan.isEmpty) {
      if (controller.isTargetLevelComplete) {
        return 'Уровень HSK ${controller.settings.targetLevel} '
            'пройден полностью.';
      }
      return 'Новых слов за сегодня: ${controller.learnedToday}. '
          'Повторять пока нечего.';
    }
    return 'Слов для повторения: ${plan.repeats.length}. '
        'Новых слов: ${plan.newWords.length}.';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final today = controller.todayPlan();
    final next = today.isEmpty ? controller.extraPlan() : today;
    final settings = controller.settings;
    final canRaiseLevel =
        controller.isTargetLevelComplete &&
        today.isEmpty &&
        settings.targetLevel < StudySettings.highestLevel;
    return Container(
      height: 316,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: palette.isDaydoshi
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.header, palette.headerEnd],
              )
            : null,
        color: palette.header,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(36, 32, 0, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _title(controller, today),
                    style: AppText.display(
                      context,
                      size: 30,
                    ).copyWith(color: palette.onHeader),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _description(controller, today),
                    style: AppText.body(context)
                        .copyWith(fontSize: 16, color: palette.onHeader),
                  ),
                  const SizedBox(height: 26),
                  if (canRaiseLevel)
                    PillButton(
                      label: 'Перейти к HSK ${settings.targetLevel + 1}',
                      icon: Icons.arrow_forward_rounded,
                      color: palette.highlight,
                      foreground: palette.onHighlight,
                      onPressed: () {
                        controller.changeSettings((current) {
                          return current.copyWith(
                            targetLevel: settings.targetLevel + 1,
                          );
                        });
                      },
                    )
                  else if (!next.isEmpty)
                    PillButton(
                      label: today.isEmpty ? 'Учить ещё' : 'Учить значение',
                      icon: Icons.bolt_rounded,
                      color: palette.isDaydoshi
                          ? palette.highlight
                          : palette.accent,
                      foreground: palette.isDaydoshi
                          ? palette.onHighlight
                          : palette.onAccent,
                      onPressed: () {
                        openTraining(
                          context,
                          title: 'Вспомни значение',
                          plan: next,
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 10,
            child: _CardFan(words: next.allWords.take(5).toList()),
          ),
        ],
      ),
    );
  }
}

class _CardFan extends StatelessWidget {
  const _CardFan({required this.words});

  static const List<Offset> _positions = [
    Offset(-0.62, -0.42),
    Offset(0.06, -0.66),
    Offset(0.72, -0.34),
    Offset(-0.42, 0.40),
    Offset(0.80, 0.52),
  ];
  static const List<double> _angles = [-0.14, 0.05, 0.13, 0.08, -0.09];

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
            alignment: Alignment(0.16, 0.86),
            child: PaperBoat(width: 132),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            word.hanzi,
            style: AppText.hanzi(context, size: 34).copyWith(color: foreground),
          ),
          Text(word.pinyin, style: TextStyle(fontSize: 13, color: foreground)),
        ],
      ),
    );
  }
}

class _AddFavouriteCard extends StatelessWidget {
  const _AddFavouriteCard({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(26, 22, 22, 22),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Icon(Icons.star_rounded, size: 34, color: palette.highlight),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Добавьте список слов для изучения',
                  style: AppText.title(context),
                ),
                const SizedBox(height: 2),
                Text(
                  'Слова из избранных списков попадают в урок первыми.',
                  style: AppText.muted(context),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          PillButton(
            label: 'Выбрать',
            color: palette.strong,
            foreground: palette.onStrong,
            onPressed: onPressed,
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
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final goal = controller.settings.dailyGoal;
    final learned = controller.learnedToday;
    final repeats = controller.todayPlan().repeats.length;
    final level = controller.levelProgress(controller.settings.targetLevel);
    return Row(
      children: [
        Expanded(
          child: _ProgressCard(
            title: 'Цель на день',
            value: '$learned из $goal',
            ring: learned / goal,
            icon: Icons.bolt_rounded,
            color: palette.accent,
            onPressed: onPressed,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _ProgressCard(
            title: 'Нужно повторить',
            value: wordsCount(repeats),
            ring: null,
            icon: Icons.replay_rounded,
            color: palette.wrong,
            onPressed: onPressed,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: _ProgressCard(
            title: 'Цель HSK ${level.level}',
            value: '${level.mastered} из ${level.total}',
            ring: level.share,
            icon: Icons.flag_rounded,
            color: palette.highlight,
            onPressed: onPressed,
          ),
        ),
      ],
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.title,
    required this.value,
    required this.ring,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String title;
  final String value;
  final double? ring;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final share = ring;
    return Pressable(
      onPressed: onPressed,
      color: palette.surface,
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          if (share == null)
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 26),
            )
          else
            ProgressRing(
              value: share,
              size: 58,
              thickness: 7,
              color: color,
              child: Icon(icon, color: palette.text, size: 22),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.muted(context)),
                const SizedBox(height: 2),
                Text(value, style: AppText.title(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
