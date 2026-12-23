import 'package:material_ui/material_ui.dart';

import '../../domain/word_list.dart';
import '../screens/word_list_screen.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class WordListCard extends StatelessWidget {
  const WordListCard({super.key, required this.list, this.showsLevel = false});

  static const double height = 116;

  final WordList list;
  final bool showsLevel;

  String get _kind {
    if (list.isOwn) {
      return 'мой список';
    }
    return showsLevel ? 'список слов · HSK ${list.level}' : 'список слов';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final mastered = controller.masteredIn(list);
    final total = list.words.length;
    final favourite = controller.isFavourite(list);
    return Stack(
      fit: StackFit.expand,
      children: [
        Pressable(
          color: palette.surface,
          onPressed: () {
            openWordList(context, list);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 20, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _kind,
                  style: AppText.muted(context).copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 40),
                    child: Text(
                      list.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title(context).copyWith(fontSize: 17),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : mastered / total,
                          minHeight: 3,
                          color: palette.strong,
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
        ),
        Positioned(
          top: 14,
          right: 14,
          child: FavouriteMark(
            selected: favourite,
            onPressed: () {
              controller.toggleFavourite(list);
            },
          ),
        ),
      ],
    );
  }
}

class FavouriteMark extends StatelessWidget {
  const FavouriteMark({
    super.key,
    required this.selected,
    required this.onPressed,
  });

  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return RoundIconButton(
      icon: selected ? AppIcons.checkBold : AppIcons.plus,
      tooltip: selected ? 'Убрать из избранного' : 'В избранное',
      color: selected ? palette.strong : palette.surfaceMuted,
      foreground: selected ? palette.onStrong : palette.text,
      size: 32,
      onPressed: onPressed,
    );
  }
}

class WordListGrid extends StatelessWidget {
  const WordListGrid({
    super.key,
    required this.lists,
    this.showsLevel = false,
    this.first,
  });

  final List<WordList> lists;
  final bool showsLevel;
  final Widget? first;

  @override
  Widget build(BuildContext context) {
    final cards = [
      ?first,
      for (final list in lists)
        WordListCard(
          key: ValueKey(list.id),
          list: list,
          showsLevel: showsLevel,
        ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisExtent: WordListCard.height,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) {
        return cards[index];
      },
    );
  }
}

class AddListCard extends StatelessWidget {
  const AddListCard({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      semanticLabel: label,
      color: palette.surface,
      onPressed: onPressed,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: palette.strong,
                  shape: BoxShape.circle,
                ),
                child: Icon(AppIcons.plus, size: 24, color: palette.onStrong),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(label, style: AppText.body(context))),
            ],
          ),
        ),
      ),
    );
  }
}
