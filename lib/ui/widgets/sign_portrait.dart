import 'package:material_ui/material_ui.dart';

import '../../domain/sign_breakdown.dart';
import '../../domain/strokes.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'stroke_painting.dart';

class SignPortrait extends StatefulWidget {
  const SignPortrait({
    super.key,
    required this.breakdown,
    required this.strokes,
    required this.size,
    this.focus,
  });

  final SignBreakdown breakdown;
  final CharacterStrokes strokes;
  final double size;
  final int? focus;

  @override
  State<SignPortrait> createState() {
    return _SignPortraitState();
  }
}

class _SignPortraitState extends State<SignPortrait>
    with SingleTickerProviderStateMixin {
  static const Duration _stroke = Duration(milliseconds: 420);

  late final StrokePainting _painting = StrokePainting(widget.strokes);
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: _stroke * widget.strokes.length,
    value: 1,
  );

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Color _colorOf(Palette palette, int stroke) {
    final parts = widget.breakdown.strokeParts;
    final part = stroke < parts.length ? parts[stroke] : null;
    final ink = part == null ? palette.text : palette.partInk(part);
    final focus = widget.focus;
    if (focus == null || focus == part) {
      return ink;
    }
    return Color.lerp(ink, palette.surface, 0.76)!;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final colors = [
      for (var index = 0; index < widget.strokes.length; index += 1)
        _colorOf(palette, index),
    ];
    return Pressable(
      semanticLabel: 'Показать, как пишется ${widget.breakdown.sign}',
      color: palette.surface,
      radius: widget.size * 0.18,
      onPressed: () {
        _motion.forward(from: 0);
      },
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _PortraitPainter(
            painting: _painting,
            motion: _motion,
            colors: colors,
            shade: palette.track,
          ),
        ),
      ),
    );
  }
}

class _PortraitPainter extends CustomPainter {
  _PortraitPainter({
    required this.painting,
    required this.motion,
    required this.colors,
    required this.shade,
  }) : super(repaint: motion);

  final StrokePainting painting;
  final Animation<double> motion;
  final List<Color> colors;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = StrokeScale(size.width, margin: 0.08);
    final position = motion.value * colors.length;
    for (var index = position.floor(); index < colors.length; index += 1) {
      painting.paintStroke(canvas, scale, index, shade);
    }
    for (var index = 0; index < colors.length; index += 1) {
      if (position >= index + 1) {
        painting.paintStroke(canvas, scale, index, colors[index]);
      } else if (position > index) {
        painting.paintPart(
          canvas,
          scale,
          index,
          colors[index],
          position - index,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PortraitPainter previous) {
    if (previous.shade != shade || previous.colors.length != colors.length) {
      return true;
    }
    for (var index = 0; index < colors.length; index += 1) {
      if (previous.colors[index] != colors[index]) {
        return true;
      }
    }
    return false;
  }
}
