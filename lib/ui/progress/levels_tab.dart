import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../plural.dart';
import '../practice/exam_screen.dart';
import '../scene/lesson_sea.dart';
import '../screens/training_screen.dart';
import '../screens/word_list_screen.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/paper_cover.dart';
import '../widgets/pressable.dart';
import 'voyage_map.dart';

class LevelsTab extends StatefulWidget {
  const LevelsTab({super.key});

  @override
  State<LevelsTab> createState() {
    return _LevelsTabState();
  }
}

class _LevelsTabState extends State<LevelsTab> {
  int? _level;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final level = _level ?? controller.settings.targetLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoyageMap(
          selectedLevel: level,
          onSelect: (value) {
            setState(() {
              _level = value;
            });
          },
        ),
        const SizedBox(height: 18),
        _LevelCover(controller: controller, level: level),
      ],
    );
  }
}

class _LevelCover extends StatelessWidget {
  const _LevelCover({required this.controller, required this.level});

  final StudyController controller;
  final int level;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(level - 1);
    final progress = controller.levelProgress(level);
    final list = controller.levelList(level);
    final plan = controller.listPlan(list);
    final best = controller.bestExam(level);
    return PaperCover(
      paper: paper,
      sign: VoyageMap.signs[level - 1],
      signSize: 300,
      signPlace: const Alignment(0.96, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HSK $level',
              style: AppText.display(
                context,
                size: 34,
              ).copyWith(color: paper.onPocket),
            ),
            const SizedBox(height: 6),
            Text(
              'Выучено ${progress.mastered} из ${wordsCount(progress.total)}. '
              'Здесь официальный список HSK 3.0 и частые слова сверх него.'
              '${best == 0 ? '' : ' Лучший пробный экзамен: $best из 100.'}',
              style: AppText.body(context).copyWith(color: paper.onPocket),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: 520,
              child: VoyageLine(share: progress.share, height: 58),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!plan.isEmpty)
                  PillButton(
                    label: 'Учить слова HSK $level',
                    icon: AppIcons.lightning,
                    color: palette.strong,
                    foreground: palette.onStrong,
                    onPressed: () {
                      openTraining(context, title: 'HSK $level', plan: plan);
                    },
                  ),
                PillButton(
                  label: 'Список слов',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    openWordList(context, list);
                  },
                ),
                PillButton(
                  label: 'Пробный экзамен',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    openExam(context, level: level);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
