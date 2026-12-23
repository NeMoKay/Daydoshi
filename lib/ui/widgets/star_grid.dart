import 'dart:math';

import 'package:material_ui/material_ui.dart';

class StarGridPainter extends CustomPainter {
  const StarGridPainter({required this.color, this.spacing = 6});

  final Color color;
  final double spacing;

  static const double _emptyCenter = 0.045;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final reach = size.shortestSide / 2;
    final paint = Paint()..color = color;
    final radius = spacing < 5 ? 0.6 : 0.85;
    for (var turn = 0; turn < 8; turn += 1) {
      final angle = turn * pi / 4;
      final stretch = turn.isOdd ? sqrt2 : 1.0;
      final direction = Offset(cos(angle), sin(angle)) * stretch;
      final step = spacing / stretch;
      for (
        var distance = max(spacing, size.shortestSide * _emptyCenter);
        distance <= reach;
        distance += step
      ) {
        canvas.drawCircle(center + direction * distance, radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(StarGridPainter previous) {
    return previous.color != color || previous.spacing != spacing;
  }
}
