import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'word_details.dart';

class WordWrap extends StatelessWidget {
  const WordWrap({super.key, required this.words, this.marked = false});

  final List<Word> words;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final word in words)
          Tooltip(
            message: '${word.pinyin}, ${word.gloss}',
            excludeFromSemantics: true,
            child: Pressable(
              color: marked ? palette.wrong : palette.surfaceMuted,
              radius: 14,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              onPressed: () {
                showWordDialog(context, word);
              },
              child: Text(
                word.hanzi,
                style: AppText.hanzi(
                  context,
                  size: 22,
                ).copyWith(color: marked ? palette.onWrong : palette.text),
              ),
            ),
          ),
      ],
    );
  }
}
