import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../scene/sea_look.dart';
import '../theme/palette.dart';
import 'paper_boat.dart';

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.size,
    required this.child,
    this.thickness = 10,
    this.color,
    this.trackColor,
    this.carriesBoat = false,
  });

  final double value;
  final double size;
  final double thickness;
  final Color? color;
  final Color? trackColor;
  final bool carriesBoat;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, animated, center) {
        return CustomPaint(
          painter: _RingPainter(
            value: animated,
            thickness: thickness,
            color: color ?? palette.accent,
            trackColor: trackColor ?? palette.track,
            boat: carriesBoat ? BoatColors.of(palette) : null,
          ),
          child: SizedBox.square(
            dimension: size,
            child: Center(child: center),
          ),
        );
      },
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.value,
    required this.thickness,
    required this.color,
    required this.trackColor,
    required this.boat,
  });

  final double value;
  final double thickness;
  final Color color;
  final Color trackColor;
  final BoatColors? boat;

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawArc(area, 0, 2 * pi, false, paint);
    if (value > 0) {
      paint.color = color;
      canvas.drawArc(area, -pi / 2, 2 * pi * value, false, paint);
    }
    final colors = boat;
    if (colors != null) {
      _paintBoat(canvas, area, colors);
    }
  }

  void _paintBoat(Canvas canvas, Rect area, BoatColors colors) {
    final angle = 2 * pi * value - pi / 2;
    final place =
        area.center + Offset(cos(angle), sin(angle)) * (area.width / 2);
    final width = thickness * 3.1;
    final height = width * PaperBoat.proportion;
    BoatDrawing.draw(
      canvas,
      Rect.fromCenter(
        center: place - Offset(0, height * 0.16),
        width: width,
        height: height,
      ),
      colors,
    );
  }

  @override
  bool shouldRepaint(_RingPainter previous) {
    return previous.value != value ||
        previous.color != color ||
        previous.trackColor != trackColor ||
        previous.thickness != thickness ||
        previous.boat != boat;
  }
}
