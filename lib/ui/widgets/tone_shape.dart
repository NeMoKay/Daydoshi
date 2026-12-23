import 'package:material_ui/material_ui.dart';

import '../../domain/syllable.dart';

class ToneShape extends StatelessWidget {
  const ToneShape({
    super.key,
    required this.tone,
    required this.color,
    this.size = const Size(36, 26),
  });

  final int tone;
  final Color color;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: size,
      painter: _ToneShapePainter(tone: tone, color: color),
    );
  }
}

class _ToneShapePainter extends CustomPainter {
  const _ToneShapePainter({required this.tone, required this.color});

  final int tone;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final thickness = size.height * 0.14;
    final area = Rect.fromLTRB(
      thickness,
      thickness,
      size.width - thickness,
      size.height - thickness,
    );
    if (tone == Syllable.neutralTone) {
      canvas.drawCircle(area.center, thickness * 0.95, Paint()..color = color);
      return;
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = thickness
      ..color = color;
    canvas.drawPath(_path(area), paint);
  }

  Path _path(Rect area) {
    final path = Path();
    switch (tone) {
      case 1:
        path.moveTo(area.left, area.top);
        path.lineTo(area.right, area.top);
      case 2:
        path.moveTo(area.left, area.top + area.height * 0.72);
        path.quadraticBezierTo(
          area.left + area.width * 0.6,
          area.top + area.height * 0.62,
          area.right,
          area.top,
        );
      case 3:
        path.moveTo(area.left, area.top + area.height * 0.62);
        path.cubicTo(
          area.left + area.width * 0.25,
          area.bottom + area.height * 0.14,
          area.left + area.width * 0.55,
          area.bottom + area.height * 0.14,
          area.right,
          area.top + area.height * 0.2,
        );
      case 4:
        path.moveTo(area.left, area.top);
        path.quadraticBezierTo(
          area.left + area.width * 0.62,
          area.top + area.height * 0.2,
          area.right,
          area.bottom,
        );
    }
    return path;
  }

  @override
  bool shouldRepaint(_ToneShapePainter previous) {
    return previous.tone != tone || previous.color != color;
  }
}
