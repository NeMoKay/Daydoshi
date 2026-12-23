import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class GoalArc extends StatelessWidget {
  const GoalArc({
    super.key,
    required this.share,
    required this.width,
    required this.child,
  });

  final double share;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SizedBox(
      width: width,
      height: width * 0.62,
      child: CustomPaint(
        painter: _ArcPainter(
          share: share.clamp(0, 1).toDouble(),
          color: palette.accent,
          trackColor: palette.track,
        ),
        child: Align(alignment: const Alignment(0, 0.75), child: child),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.share,
    required this.color,
    required this.trackColor,
  });

  static const double _start = pi * 0.94;
  static const double _sweep = pi * 1.12;

  final double share;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final thickness = size.width * 0.09;
    final area = Rect.fromLTWH(
      thickness / 2,
      thickness / 2,
      size.width - thickness,
      size.width - thickness,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = thickness
      ..color = trackColor;
    canvas.drawArc(area, _start, _sweep, false, paint);
    if (share > 0) {
      paint.color = color;
      canvas.drawArc(area, _start, _sweep * share, false, paint);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter previous) {
    return previous.share != share ||
        previous.color != color ||
        previous.trackColor != trackColor;
  }
}
