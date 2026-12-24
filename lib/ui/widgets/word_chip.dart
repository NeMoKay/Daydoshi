import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/word.dart';
import '../services_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'sound_button.dart';
import 'toned_pinyin.dart';

class WordChip extends StatelessWidget {
  const WordChip({super.key, required this.word});

  static const double _width = 236;

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final speaker = ServicesScope.of(context).speaker;
    final asset = SpeechAssets.word(word)!;
    return SizedBox(
      width: _width,
      child: Pressable(
        semanticLabel: 'Послушать ${word.hanzi}',
        color: palette.surfaceMuted,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        onPressed: () {
          speaker.play(asset);
        },
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word.hanzi, style: AppText.hanzi(context, size: 28)),
                    TonedPinyin(
                      pinyin: word.pinyin,
                      size: 16,
                      count: word.characters.length,
                    ),
                    Text(
                      word.gloss,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.muted(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ValueListenableBuilder<String?>(
                valueListenable: speaker.playing,
                builder: (context, playing, child) {
                  return SoundWaves(
                    size: 18,
                    color: palette.text,
                    active: playing == asset,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
