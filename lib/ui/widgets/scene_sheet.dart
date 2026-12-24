import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../scene/sea_look.dart';
import '../scene/sea_scene.dart';
import '../study_scope.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'fading_scroll.dart';
import 'word_details.dart';

class SceneSheet extends StatelessWidget {
  const SceneSheet({
    super.key,
    required this.width,
    required this.words,
    required this.child,
    required this.footer,
  });

  final double width;
  final List<Word> words;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return SeaScene(
          height: constraints.maxHeight,
          look: SeaLook.of(palette, StudyScope.of(context).now),
          textWidth: width + 44,
          textShare: 0.62,
          words: words,
          onWord: (word) {
            showWordDialog(context, word);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(36, 24, 36, 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: width,
                child: PaperSheet(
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
                          padding: const EdgeInsets.fromLTRB(34, 30, 34, 22),
                          child: child,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(34, 6, 34, 30),
                        child: footer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
