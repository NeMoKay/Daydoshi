import 'package:material_ui/material_ui.dart';

import '../../domain/study_event.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'tone_shape.dart';

class ModeIcon extends StatelessWidget {
  const ModeIcon({super.key, required this.mode, required this.color});

  final StudyMode mode;
  final Color color;

  bool get _hasSoundBehind {
    return mode == StudyMode.meaning || mode == StudyMode.tones;
  }

  @override
  Widget build(BuildContext context) {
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
        width: 42,
        height: 40,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: _Sheet(
                color: color,
                child: _front(sign, sound, tone, brush),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: _Sheet(
                color: color,
                fill: Palette.of(context).strong,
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
  const _Sheet({required this.color, required this.child, this.fill});

  final Color color;
  final Color? fill;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 23,
      height: 29,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color, width: 1.2),
      ),
      child: child,
    );
  }
}
