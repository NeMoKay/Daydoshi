import 'package:material_ui/material_ui.dart';

import '../../domain/word_list.dart';
import '../screens/word_list_screen.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../theme/topic_look.dart';
import 'pressable.dart';
import 'topic_tile.dart';

class WordListCard extends StatelessWidget {
  const WordListCard({super.key, required this.list, this.showsLevel = false});

  static const double height = 116;

  final WordList list;
  final bool showsLevel;

  String? get _kind {
    if (list.isOwn) {
      return 'мой список';
    }
    return showsLevel ? list.levelName : null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final mastered = controller.masteredIn(list);
    final total = list.words.length;
    final favourite = controller.isFavourite(list);
    final look = TopicLook.of(list);
    final kind = _kind;
    return Stack(
      fit: StackFit.expand,
      children: [
        Pressable(
          color: palette.surface,
          depth: PaperDepth.card,
          onPressed: () {
            openWordList(context, list);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
            child: Row(
              children: [
                TopicTile(look: look),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kind != null)
                        Text(
                          kind,
                          style: AppText.muted(context).copyWith(fontSize: 13),
                        ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 34),
                          child: Text(
                            list.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title(context).copyWith(
                              fontSize: 17,
                              height: 1.2,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: PaperBar(
                              value: total == 0 ? 0 : mastered / total,
                              color: palette.paper(look.paper).folder,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '$mastered из $total',
                            style: AppText.muted(context)
                                .copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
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

class PaperBar extends StatelessWidget {
  const PaperBar({
    super.key,
    required this.value,
    required this.color,
    this.thickness = 6,
  });

  final double value;
  final Color color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(thickness / 2),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1).toDouble(),
        minHeight: thickness,
        color: color,
        backgroundColor: Palette.of(context).track,
      ),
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
      color: selected ? palette.highlight : palette.surfaceMuted,
      foreground: selected ? palette.onHighlight : palette.text,
      size: 32,
      depth: PaperDepth.flat,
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
      clipBehavior: Clip.none,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 360,
        mainAxisExtent: WordListCard.height,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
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
      depth: PaperDepth.card,
      onPressed: onPressed,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(AppIcons.plus, size: 28, color: palette.text),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: AppText.title(context)
                      .copyWith(fontSize: 17, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
