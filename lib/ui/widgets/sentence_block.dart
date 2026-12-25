import 'package:material_ui/material_ui.dart';

import '../../domain/analysis/sentence.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'reading_switches.dart';
import 'toned_pinyin.dart';

class SentenceBlock extends StatelessWidget {
  const SentenceBlock({
    super.key,
    required this.sentence,
    required this.layers,
    required this.highlighted,
    required this.onPressed,
    this.marked = false,
    this.action,
    this.size = 27,
  });

  final Sentence sentence;
  final Set<ReadingLayer> layers;
  final bool highlighted;
  final VoidCallback? onPressed;
  final bool marked;
  final Widget? action;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final button = action;
    final showsTranslation = layers.contains(ReadingLayer.translation);
    final translated = sentence.translation.isNotEmpty;
    return Pressable(
      color: highlighted ? palette.surfaceMuted : palette.surface,
      radius: 22,
      selected: highlighted,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 13),
      onPressed: onPressed,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: size * 0.2, right: 14),
            child: _Number(
              value: sentence.number,
              strong: highlighted || marked,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  layers.contains(ReadingLayer.spaces)
                      ? sentence.spaced
                      : sentence.chinese,
                  style: AppText.hanzi(context, size: size),
                ),
                if (layers.contains(ReadingLayer.pinyin)) ...[
                  const SizedBox(height: 4),
                  TonedPinyin(pinyin: sentence.pinyin, size: 16),
                ],
                if (showsTranslation) ...[
                  const SizedBox(height: 5),
                  Text(
                    translated
                        ? sentence.translation
                        : 'По словам: ${sentence.literal}',
                    style: AppText.body(context)
                        .copyWith(color: palette.textMuted),
                  ),
                ],
              ],
            ),
          ),
          if (button != null) ...[const SizedBox(width: 10), button],
        ],
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.strong});

  static const double _side = 28;

  final int value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: _side,
      height: _side,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: strong ? palette.highlight : palette.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$value',
        style: AppText.muted(context).copyWith(
          height: 1.1,
          fontWeight: FontWeight.w700,
          color: strong ? palette.onHighlight : palette.text,
        ),
      ),
    );
  }
}
