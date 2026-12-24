import 'package:material_ui/material_ui.dart';

import '../../domain/study_event.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'tone_shape.dart';

class ModeIcon extends StatelessWidget {
  const ModeIcon({super.key, required this.mode});

  static const Map<StudyMode, int> _papers = {
    StudyMode.meaning: 0,
    StudyMode.tones: 3,
    StudyMode.writing: 1,
    StudyMode.pronunciation: 2,
  };

  final StudyMode mode;

  bool get _hasSoundBehind {
    return mode == StudyMode.meaning || mode == StudyMode.tones;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(_papers[mode]!);
    final color = paper.onPocket;
    final sign = Text(
      '文',
      style: TextStyle(
        fontFamily: AppFonts.chinese,
        fontSize: 15,
        height: 1,
        color: color,
      ),
    );
    final sound = Text(
      'ă',
      style: TextStyle(fontSize: 14, height: 1, color: color),
    );
    final tone = ToneShape(tone: 3, color: color, size: const Size(17, 14));
    final brush = Icon(AppIcons.scribbleLoop, size: 16, color: color);
    return ExcludeSemantics(
      child: SizedBox(
        width: 48,
        height: 44,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: _Sheet(
                color: Color.lerp(paper.pocket, palette.surface, 0.55)!,
                shade: palette.shade,
                child: _front(sign, sound, tone, brush),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: _Sheet(
                color: paper.pocket,
                shade: palette.shade,
                child: _hasSoundBehind ? sound : sign,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _front(Widget sign, Widget sound, Widget tone, Widget brush) {
    switch (mode) {
      case StudyMode.meaning:
        return sign;
      case StudyMode.tones:
        return tone;
      case StudyMode.writing:
        return brush;
      case StudyMode.pronunciation:
        return sound;
    }
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.color, required this.shade, required this.child});

  final Color color;
  final Color shade;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 27,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: shade.withValues(alpha: 0.2),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
