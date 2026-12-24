import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/study_event.dart';
import '../../domain/study_settings.dart';
import '../plural.dart';
import '../practice/tone_pair_map.dart';
import '../practice/tone_pairs_screen.dart';
import '../screens/training_screen.dart';
import '../screens/word_list_screen.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/bounty_poster.dart';
import '../widgets/mode_icon.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import '../widgets/word_list_card.dart';
import '../widgets/word_wrap.dart';
import 'activity_map.dart';
import 'progress_panel.dart';
import 'review_forecast.dart';

class StatisticsTab extends StatelessWidget {
  const StatisticsTab({super.key});

  static const double _gap = 18;
  static const int _shownHardWords = 18;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final level = controller.settings.targetLevel;
    final trainer = controller.practice.tonePairs(level);
    final hard = controller.hardWords();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (palette.isDaydoshi)
                BountyPoster(learnedWords: controller.learnedHere())
              else
                _WordsCover(controller: controller),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  children: [
                    _Numbers(controller: controller),
                    const SizedBox(height: _gap),
                    Expanded(child: _Skills(controller: controller)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: _gap),
        const ProgressPanel(title: 'Дни занятий', child: ActivityMap()),
        const SizedBox(height: _gap),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                flex: 10,
                child: ProgressPanel(
                  title: 'Повторить на неделе',
                  note: 'Сколько слов пора вспомнить по дням',
                  child: ReviewForecast(),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                flex: 11,
                child: ProgressPanel(
                  title: 'Пары тонов',
                  note: 'Доля верных ответов на слух, HSK $level',
                  child: TonePairMap(
                    trainer: trainer,
                    cellHeight: 40,
                    onSelected: (pair) {
                      openTonePairs(context, level: level, only: pair);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        if (hard.isNotEmpty) ...[
          const SizedBox(height: _gap),
          ProgressPanel(
            title: 'Трудные слова',
            note: 'В них ошибок больше всего',
            action: PillButton(
              label: 'Повторить',
              compact: true,
              color: palette.accent,
              foreground: palette.onAccent,
              onPressed: () {
                openTraining(
                  context,
                  title: 'Трудные слова',
                  plan: controller.hardPlan(),
                );
              },
            ),
            child: WordWrap(words: hard.take(_shownHardWords).toList()),
          ),
        ],
      ],
    );
  }
}

class _WordsCover extends StatelessWidget {
  const _WordsCover({required this.controller});

  final StudyController controller;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(0);
    final learned = controller.learnedHere();
    final word = plural(learned, 'слово', 'слова', 'слов').split(' ').last;
    return SizedBox(
      width: BountyPoster.width,
      child: PaperCover(
        paper: paper,
        sign: '知',
        signSize: 250,
        signPlace: const Alignment(1.6, 0.2),
        waveHeight: 110,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Выучено',
                style: AppText.heading(
                  context,
                  size: 20,
                ).copyWith(color: paper.onPocket),
              ),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(
                  groupedNumber(learned),
                  style: AppText.display(
                    context,
                    size: 76,
                  ).copyWith(height: 1.1, color: paper.onPocket),
                ),
              ),
              Text(
                word,
                style: AppText.title(context).copyWith(color: paper.onPocket),
              ),
              const Spacer(),
              Text(
                'Всего ты знаешь ${groupedNumber(controller.masteredTotal)} '
                'из ${groupedNumber(controller.courseTotal)} слов '
                'HSK 1–${StudySettings.highestLevel}.',
                style: AppText.body(context)
                    .copyWith(height: 1.35, color: paper.onPocket),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Numbers extends StatelessWidget {
  const _Numbers({required this.controller});

  final StudyController controller;

  @override
  Widget build(BuildContext context) {
    final answers = controller.totalAnswers;
    final streak = controller.streak;
    final best = controller.bestStreak;
    return Row(
      children: [
        Expanded(
          child: _NumberTile(
            title: 'Дней подряд',
            value: '$streak',
            note: 'лучшая серия: $best',
          ),
        ),
        const SizedBox(width: StatisticsTab._gap),
        Expanded(
          child: _NumberTile(
            title: 'Ответов',
            value: groupedNumber(answers),
            note: 'на карточки уроков',
          ),
        ),
        const SizedBox(width: StatisticsTab._gap),
        Expanded(
          child: _NumberTile(
            title: 'Верных',
            value: answers == 0
                ? '0%'
                : '${(controller.totalPassed * 100 / answers).round()}%',
            note: answers == 0 ? 'ответов ещё нет' : 'из всех ответов',
          ),
        ),
      ],
    );
  }
}

class _NumberTile extends StatelessWidget {
  const _NumberTile({
    required this.title,
    required this.value,
    required this.note,
  });

  final String title;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return PaperSheet(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(22, 18, 18, 16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.body(context).copyWith(height: 1.2)),
            const SizedBox(height: 5),
            FittedBox(
              child: Text(
                value,
                style: AppText.display(
                  context,
                  size: 34,
                ).copyWith(height: 1.15),
              ),
            ),
            const SizedBox(height: 3),
            Text(note, maxLines: 1, style: AppText.muted(context)),
          ],
        ),
      ),
    );
  }
}

class _Skills extends StatelessWidget {
  const _Skills({required this.controller});

  final StudyController controller;

  @override
  Widget build(BuildContext context) {
    return ProgressPanel(
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final pair in modeRows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(
                children: [
                  Expanded(
                    child: _Skill(mode: pair.first, controller: controller),
                  ),
                  const SizedBox(width: 34),
                  Expanded(
                    child: _Skill(mode: pair.last, controller: controller),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Skill extends StatelessWidget {
  const _Skill({required this.mode, required this.controller});

  final StudyMode mode;
  final StudyController controller;

  String get _title {
    switch (mode) {
      case StudyMode.meaning:
        return 'Значения';
      case StudyMode.tones:
        return 'Тоны';
      case StudyMode.writing:
        return 'Письмо';
      case StudyMode.pronunciation:
        return 'Речь';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final accuracy = controller.accuracyOf(mode);
    final note = accuracy == null
        ? 'ответов ещё нет'
        : 'верно ${(accuracy * 100).round()}%';
    return MergeSemantics(
      child: Row(
        children: [
          ModeIcon(mode: mode),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title(context),
                      ),
                    ),
                    Text(
                      wordsCount(controller.learnedHere(mode)),
                      style: AppText.body(context),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                PaperBar(
                  value: accuracy ?? 0,
                  color: palette.accent,
                  thickness: 8,
                ),
                const SizedBox(height: 4),
                Text(note, style: AppText.muted(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
