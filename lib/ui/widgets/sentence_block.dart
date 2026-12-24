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
    this.action,
    this.size = 27,
  });

  final Sentence sentence;
  final Set<ReadingLayer> layers;
  final bool highlighted;
  final VoidCallback? onPressed;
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
      radius: 18,
      selected: highlighted,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      onPressed: onPressed,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 30,
            child: Padding(
              padding: EdgeInsets.only(top: size * 0.24),
              child: Text('${sentence.number}', style: AppText.muted(context)),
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
                  const SizedBox(height: 8),
                  Divider(height: 1, color: palette.track),
                  const SizedBox(height: 8),
                  Text(
                    translated
                        ? sentence.translation
                        : 'По словам: ${sentence.literal}',
                    style: translated
                        ? AppText.body(context)
                        : AppText.muted(context),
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
