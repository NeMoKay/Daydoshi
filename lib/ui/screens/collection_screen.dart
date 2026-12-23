import 'package:material_ui/material_ui.dart';

import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/section_title.dart';
import '../widgets/word_list_card.dart';

Future<void> openCollection(BuildContext context, int level) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return CollectionScreen(level: level);
      },
    ),
  );
}

class CollectionScreen extends StatelessWidget {
  const CollectionScreen({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final progress = controller.levelProgress(level);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 10),
            child: Row(
              children: [
                RoundIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: 'Назад',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(
                    'HSK $level',
                    style: AppText.display(context, size: 32),
                  ),
                ),
                Text(
                  'выучено ${progress.mastered} из ${progress.total}',
                  style: AppText.muted(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageBody(
              top: 8,
              children: [
                WordListGrid(
                  lists: [
                    controller.levelList(level),
                    ...controller.topicLists(level),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
