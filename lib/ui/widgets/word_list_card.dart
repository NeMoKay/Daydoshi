import 'package:material_ui/material_ui.dart';

import '../../domain/word_list.dart';
import '../screens/word_list_screen.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class WordListCard extends StatelessWidget {
  const WordListCard({super.key, required this.list, this.showLevel = false});

  final WordList list;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final mastered = controller.masteredIn(list);
    final total = list.words.length;
    final preview = list.words.take(3).map((word) => word.hanzi).join('  ');
    return Pressable(
      color: palette.surface,
      onPressed: () {
        openWordList(context, list);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              preview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.hanzi(context, size: 23),
            ),
            const Spacer(),
            Text(
              showLevel ? '${list.title} · HSK ${list.level}' : list.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.title(context).copyWith(fontSize: 15.5),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : mastered / total,
                      minHeight: 6,
                      color: palette.accent,
                      backgroundColor: palette.track,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$mastered из $total',
                  style: AppText.muted(context).copyWith(fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WordListGrid extends StatelessWidget {
  const WordListGrid({super.key, required this.lists, this.showLevel = false});

  final List<WordList> lists;
  final bool showLevel;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 270,
        mainAxisExtent: 142,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
      ),
      itemCount: lists.length,
      itemBuilder: (context, index) {
        return WordListCard(list: lists[index], showLevel: showLevel);
      },
    );
  }
}
