import 'package:material_ui/material_ui.dart';

import '../../domain/practice/phrase_exercise.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/pressable.dart';

class PhraseBoard extends StatelessWidget {
  const PhraseBoard({
    super.key,
    required this.exercise,
    required this.checked,
    required this.onPlace,
    required this.onTakeBack,
    this.showsPinyin,
  });

  static const double _lineHeight = 74;

  final PhraseExercise exercise;
  final bool checked;
  final ValueChanged<int> onPlace;
  final ValueChanged<int> onTakeBack;
  final bool? showsPinyin;

  Color _colorOf(Palette palette, int place, int index) {
    if (!checked) {
      return palette.paper(index).pocket;
    }
    if (exercise.isRight || place < exercise.rightStart) {
      return palette.right;
    }
    return palette.wrong;
  }

  Color _inkOf(Palette palette, int place, int index) {
    if (!checked) {
      return palette.paper(index).onPocket;
    }
    if (exercise.isRight || place < exercise.rightStart) {
      return palette.onRight;
    }
    return palette.onWrong;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final placed = exercise.placed;
    final showsPinyin =
        this.showsPinyin ?? StudyScope.of(context).settings.showsExamplePinyin;
    return Column(
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: _lineHeight + 28),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surfaceMuted.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            runAlignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final (place, index) in placed.indexed)
                PhraseTileCard(
                  key: ValueKey('placed $index'),
                  tile: exercise.tiles[index],
                  color: _colorOf(palette, place, index),
                  ink: _inkOf(palette, place, index),
                  showsPinyin: showsPinyin,
                  onPressed: checked
                      ? null
                      : () {
                          onTakeBack(index);
                        },
                ),
              if (placed.isEmpty)
                SizedBox(
                  height: _lineHeight,
                  child: Center(
                    child: Text(
                      'Нажимай на карточки по порядку',
                      style: AppText.muted(context).copyWith(fontSize: 16),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!checked) ...[
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 12,
            children: [
              for (var index = 0; index < exercise.tiles.length; index += 1)
                Visibility(
                  key: ValueKey('tile $index'),
                  visible: !exercise.isPlaced(index),
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: PhraseTileCard(
                    tile: exercise.tiles[index],
                    color: palette.surface,
                    ink: palette.text,
                    showsPinyin: showsPinyin,
                    onPressed: exercise.isFull
                        ? null
                        : () {
                            onPlace(index);
                          },
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class PhraseTileCard extends StatelessWidget {
  const PhraseTileCard({
    super.key,
    required this.tile,
    required this.color,
    required this.ink,
    required this.showsPinyin,
    required this.onPressed,
  });

  final PhraseTile tile;
  final Color color;
  final Color ink;
  final bool showsPinyin;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: tile.text,
      color: color,
      radius: 18,
      depth: PaperDepth.card,
      onPressed: onPressed,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 9),
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showsPinyin)
              Text(
                tile.pinyin.isEmpty ? ' ' : tile.pinyin,
                style: AppText.pinyin(
                  context,
                  size: 14,
                ).copyWith(height: 1.2, color: ink),
              ),
            Text(
              tile.text,
              style: AppText.hanzi(
                context,
                size: 29,
              ).copyWith(height: 1.25, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}
