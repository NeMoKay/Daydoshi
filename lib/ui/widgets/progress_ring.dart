import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.size,
    required this.child,
    this.thickness = 10,
    this.color,
    this.trackColor,
    this.showsBead = false,
  });

  final double value;
  final double size;
  final double thickness;
  final Color? color;
  final Color? trackColor;
  final bool showsBead;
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
            showsBead: showsBead,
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
    required this.showsBead,
  });

  final double value;
  final double thickness;
  final Color color;
  final Color trackColor;
  final bool showsBead;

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
    if (showsBead) {
      _paintBead(canvas, area);
    }
  }

  void _paintBead(Canvas canvas, Rect area) {
    final angle = 2 * pi * value - pi / 2;
    final direction = Offset(cos(angle), sin(angle));
    final place = area.center + direction * (area.width / 2);
    canvas
      ..drawCircle(
        place,
        thickness * 0.72,
        Paint()..color = const Color(0xFFFFFFFF),
      )
      ..drawCircle(
        place + Offset(-direction.dy, direction.dx) * thickness * 0.16,
        thickness * 0.34,
        Paint()..color = const Color(0xFF0C0C0E),
      );
  }

  @override
  bool shouldRepaint(_RingPainter previous) {
    return previous.value != value ||
        previous.color != color ||
        previous.trackColor != trackColor ||
        previous.thickness != thickness;
  }
}
