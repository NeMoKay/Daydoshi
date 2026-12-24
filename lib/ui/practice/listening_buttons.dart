import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../services_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/pressable.dart';
import '../widgets/sound_button.dart';

class ListeningButtons extends StatelessWidget {
  const ListeningButtons({super.key, required this.asset, this.size = 92});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final speaker = ServicesScope.of(context).speaker;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ValueListenableBuilder<String?>(
          valueListenable: speaker.playing,
          builder: (context, playing, child) {
            final active = playing == asset;
            return Tooltip(
              message: 'Послушать (R)',
              excludeFromSemantics: true,
              child: Pressable(
                semanticLabel: 'Послушать',
                color: active ? palette.highlight : palette.strong,
                radius: size / 2,
                depth: PaperDepth.card,
                onPressed: () {
                  speaker.play(asset);
                },
                child: SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: SoundWaves(
                      size: size * 0.42,
                      color: active ? palette.onHighlight : palette.onStrong,
                      active: active,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 14),
        Tooltip(
          message: 'Послушать медленно (S)',
          excludeFromSemantics: true,
          child: Pressable(
            semanticLabel: 'Послушать медленно',
            color: palette.surfaceMuted,
            radius: 24,
            depth: PaperDepth.low,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            onPressed: () {
              speaker.play(asset, rate: Speaker.slowRate);
            },
            child: Text('медленнее', style: AppText.body(context)),
          ),
        ),
      ],
    );
  }
}
