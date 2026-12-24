import 'package:material_ui/material_ui.dart';

import '../../domain/practice/practice_log.dart';
import '../../domain/practice/tone_pairs.dart';
import '../plural.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/tone_shape.dart';

class TonePairMap extends StatelessWidget {
  const TonePairMap({
    super.key,
    required this.trainer,
    this.onSelected,
    this.cellHeight = 56,
  });

  static const double _header = 52;
  static const double _gap = 6;

  final TonePairTrainer trainer;
  final ValueChanged<TonePair>? onSelected;
  final double cellHeight;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: _header),
            for (final tone in TonePair.seconds)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: _gap, bottom: 8),
                  child: Center(
                    child: ToneShape(
                      tone: tone,
                      color: palette.toneColor(tone),
                      size: const Size(24, 18),
                    ),
                  ),
                ),
              ),
          ],
        ),
        for (final first in TonePair.firsts)
          Padding(
            padding: const EdgeInsets.only(bottom: _gap),
            child: Row(
              children: [
                SizedBox(
                  width: _header,
                  child: Center(
                    child: ToneShape(
                      tone: first,
                      color: palette.toneColor(first),
                      size: const Size(24, 18),
                    ),
                  ),
                ),
                for (final second in TonePair.seconds)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: _gap),
                      child: _PairCell(
                        pair: TonePair(first, second),
                        trainer: trainer,
                        height: cellHeight,
                        onSelected: onSelected,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PairCell extends StatelessWidget {
  const _PairCell({
    required this.pair,
    required this.trainer,
    required this.height,
    required this.onSelected,
  });

  final TonePair pair;
  final TonePairTrainer trainer;
  final double height;
  final ValueChanged<TonePair>? onSelected;

  String get _tooltip {
    final words = wordsCount(trainer.wordsOf(pair));
    final share = trainer.shareOf(pair);
    if (share == null) {
      return '$pair, $words. Ответов пока нет';
    }
    final count = trainer.log.about(PracticeKind.tonePair, pair.code);
    final recent = count.answers.clamp(0, PracticeCount.recentSize);
    return '$pair, $words. Верно ${(share * recent).round()} '
        'из $recent последних';
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final share = trainer.shareOf(pair);
    final color = share == null
        ? palette.surfaceMuted
        : Color.lerp(palette.track, palette.accent, 0.12 + share * 0.88)!;
    final ink = share != null && share > 0.55 ? palette.onAccent : palette.text;
    final select = onSelected;
    final able = select != null && trainer.wordsOf(pair) > 0;
    return Tooltip(
      message: _tooltip,
      excludeFromSemantics: true,
      child: Pressable(
        semanticLabel: _tooltip,
        color: color,
        radius: 14,
        onPressed: able
            ? () {
                select(pair);
              }
            : null,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Center(
            child: ExcludeSemantics(
              child: Text(
                share == null ? '$pair' : '${(share * 100).round()}%',
                style: AppText.body(context).copyWith(
                  height: 1.1,
                  fontWeight: share == null ? FontWeight.w400 : FontWeight.w700,
                  color: share == null ? palette.textMuted : ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
