import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../scene/paper_confetti.dart';
import '../scene/sea_look.dart';
import '../scene/sea_scene.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/fading_scroll.dart';
import '../widgets/pressable.dart';
import '../widgets/seal_stamp.dart';
import '../widgets/word_details.dart';
import 'new_seals.dart';

class SummaryScene extends StatelessWidget {
  const SummaryScene({
    super.key,
    required this.seal,
    required this.words,
    required this.children,
    required this.actions,
    this.celebrates = true,
  });

  static const double _panelWidth = 500;

  final String? seal;
  final List<Word> words;
  final List<Widget> children;
  final List<Widget> actions;
  final bool celebrates;

  @override
  Widget build(BuildContext context) {
    final seal = this.seal;
    final palette = Palette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SeaScene(
          height: constraints.maxHeight,
          look: SeaLook.of(palette, StudyScope.of(context).now),
          textWidth: _panelWidth + 44,
          textShare: 0.62,
          words: words.take(5).toList(),
          onWord: (word) {
            showWordDialog(context, word);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (celebrates) const PaperConfetti(),
              Padding(
                padding: const EdgeInsets.fromLTRB(36, 28, 36, 28),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: _panelWidth,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        PaperSheet(
                          radius: 38,
                          depth: PaperDepth.floating,
                          clips: true,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                child: FadingScroll(
                                  color: palette.surface,
                                  padding: const EdgeInsets.fromLTRB(
                                    34,
                                    32,
                                    34,
                                    22,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: children,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  34,
                                  6,
                                  34,
                                  28,
                                ),
                                child: Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: actions,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (seal != null)
                          Positioned(
                            right: -30,
                            top: -12,
                            child: PressedSeal(
                              child: SealStamp(text: seal, angle: 0.16),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PracticeSummary extends StatelessWidget {
  const PracticeSummary({
    super.key,
    required this.right,
    required this.total,
    required this.words,
    required this.onAgain,
    this.child,
  });

  final int right;
  final int total;
  final List<Word> words;
  final VoidCallback onAgain;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SummaryScene(
      seal: right == total ? '满分' : '完成',
      words: words,
      actions: [
        PillButton(
          label: 'Ещё раз',
          color: palette.accent,
          foreground: palette.onAccent,
          autofocus: true,
          onPressed: onAgain,
        ),
        PillButton(
          label: 'Готово',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
      children: [
        Text(
          right == total ? 'Без единой ошибки' : 'Тренировка пройдена',
          style: AppText.display(context, size: 36),
        ),
        const SizedBox(height: 14),
        Text('Верно: $right из $total.', style: AppText.title(context)),
        ?child,
        const NewSeals(),
      ],
    );
  }
}
