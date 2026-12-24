import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/palette.dart';
import 'hanzi_tiles.dart';
import 'paper_cover.dart';

class WordCover extends StatelessWidget {
  const WordCover({
    super.key,
    required this.word,
    required this.actions,
    this.cell = 104,
  });

  final Word word;
  final List<Widget> actions;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return WavyCover(
      paper: palette.paper(word.id),
      sign: word.hanzi.characters.first,
      signSize: 240,
      signPlace: const Alignment(1.05, 0.2),
      edge: palette.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 22, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: HanziTiles(word: word, cell: cell),
                ),
              ),
            ),
            const SizedBox(width: 14),
            ...actions,
          ],
        ),
      ),
    );
  }
}
