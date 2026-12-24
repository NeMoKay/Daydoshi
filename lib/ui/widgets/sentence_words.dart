import 'package:material_ui/material_ui.dart';

import '../../domain/analysis/sentence_part.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'toned_pinyin.dart';

class SentenceWords extends StatelessWidget {
  const SentenceWords({
    super.key,
    required this.parts,
    required this.chosen,
    required this.marked,
    required this.numbersOf,
    required this.onChosen,
  });

  final List<SentencePart> parts;
  final SentencePart? chosen;
  final List<SentencePart> marked;
  final List<int> Function(SentencePart part) numbersOf;
  final ValueChanged<SentencePart> onChosen;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 2,
      runSpacing: 6,
      children: [
        for (final part in parts)
          if (part.isPunctuation)
            _Sign(text: part.text)
          else
            _WordTile(
              part: part,
              numbers: numbersOf(part),
              chosen: identical(part, chosen),
              marked: marked.any((other) {
                return identical(other, part);
              }),
              onPressed: () {
                onChosen(part);
              },
            ),
      ],
    );
  }
}

class _Sign extends StatelessWidget {
  const _Sign({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Text(text, style: AppText.hanzi(context, size: 28)),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({
    required this.part,
    required this.numbers,
    required this.chosen,
    required this.marked,
    required this.onPressed,
  });

  final SentencePart part;
  final List<int> numbers;
  final bool chosen;
  final bool marked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final border = chosen
        ? palette.accent
        : marked
        ? palette.highlight
        : Colors.transparent;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: border, width: 2),
    );
    return Semantics(
      button: true,
      selected: chosen,
      label: 'Слово ${part.text}',
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: chosen || marked ? palette.surfaceMuted : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 18,
                  child: TonedPinyin(
                    pinyin: part.pinyin,
                    size: 13,
                    count: part.text.length,
                  ),
                ),
                Text(part.text, style: AppText.hanzi(context, size: 28)),
                SizedBox(
                  height: 15,
                  child: Text(
                    numbers.join(' '),
                    style: AppText.muted(context).copyWith(fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
