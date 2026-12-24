import 'package:material_ui/material_ui.dart';

import '../../domain/analysis/sentence_part.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'toned_pinyin.dart';

class SentenceWords extends StatelessWidget {
  const SentenceWords({
    super.key,
    required this.parts,
    required this.chosen,
    required this.marked,
    required this.numbersOf,
    required this.onChosen,
    required this.ink,
  });

  final List<SentencePart> parts;
  final SentencePart? chosen;
  final List<SentencePart> marked;
  final List<int> Function(SentencePart part) numbersOf;
  final ValueChanged<SentencePart> onChosen;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 8,
      children: [
        for (final part in parts)
          if (part.isPunctuation)
            _Sign(text: part.text, color: ink)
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
  const _Sign({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 25),
      child: Text(
        text,
        style: AppText.hanzi(context, size: 28).copyWith(color: color),
      ),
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
        : palette.rim;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: border, width: chosen || marked ? 3 : 1),
    );
    return Semantics(
      button: true,
      selected: chosen,
      label: 'Слово ${part.text}',
      excludeSemantics: true,
      onTap: onPressed,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: PaperShadow.of(palette, PaperDepth.low),
        ),
        child: Material(
          color: palette.surface,
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 7),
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
                  Text(
                    part.text,
                    style: AppText.hanzi(
                      context,
                      size: 28,
                    ).copyWith(height: 1.25),
                  ),
                  if (numbers.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final number in numbers) _RuleMark(number: number),
                      ],
                    )
                  else
                    const SizedBox(height: _RuleMark.side),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleMark extends StatelessWidget {
  const _RuleMark({required this.number});

  static const double side = 16;

  final int number;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: side,
      height: side,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.highlight,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$number',
        style: TextStyle(
          fontSize: 11,
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: palette.onHighlight,
        ),
      ),
    );
  }
}
