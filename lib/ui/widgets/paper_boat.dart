import 'package:material_ui/material_ui.dart';

import '../scene/sea_look.dart';
import '../theme/palette.dart';

class PaperBoat extends StatelessWidget {
  const PaperBoat({super.key, this.width = 150});

  static const double proportion = 0.78;

  final double width;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, width * proportion),
        painter: _BoatPainter(BoatColors.of(Palette.of(context))),
      ),
    );
  }
}

class BoatDrawing {
  const BoatDrawing._();

  static const double _width = 200;
  static const Offset mast = Offset(0.5, 0.02);

  static void draw(Canvas canvas, Rect area, BoatColors colors) {
    canvas
      ..save()
      ..translate(area.left, area.top)
      ..scale(area.width / _width);
    _drawUnscaled(canvas, colors);
    canvas.restore();
  }

  static void _facet(
    Canvas canvas,
    List<Offset> points,
    Color from,
    Color to, {
    Alignment begin = Alignment.topCenter,
    Alignment end = Alignment.bottomCenter,
  }) {
    final path = Path()..addPolygon(points, true);
    final area = path.getBounds();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: begin,
          end: end,
          colors: [from, to],
        ).createShader(area),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.4
        ..color = Color.lerp(from, to, 0.4)!,
    );
  }

  static void _drawUnscaled(Canvas canvas, BoatColors colors) {
    Color darker(Color color, double share) {
      return Color.lerp(color, const Color(0xFF1A0A08), share)!;
    }

    canvas.drawLine(
      const Offset(100, 30),
      const Offset(100, 3),
      Paint()
        ..color = darker(colors.hullShade, 0.45)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    final flag = Path()
      ..moveTo(101, 4)
      ..cubicTo(112, -1, 120, 9, 133, 4)
      ..lineTo(127, 12)
      ..lineTo(134, 19)
      ..cubicTo(121, 24, 112, 14, 101, 20)
      ..close();
    canvas.drawPath(
      flag,
      Paint()
        ..shader = LinearGradient(
          colors: [colors.flag, darker(colors.flag, 0.16)],
        ).createShader(const Rect.fromLTWH(101, 0, 33, 24)),
    );
    _facet(
      canvas,
      const [Offset(5, 72), Offset(100, 84), Offset(195, 72), Offset(100, 100)],
      darker(colors.inside, 0.1),
      darker(colors.inside, 0.35),
    );
    _facet(
      canvas,
      const [Offset(100, 24), Offset(100, 104), Offset(54, 92)],
      colors.sail,
      Color.lerp(colors.sail, colors.sailShade, 0.5)!,
      begin: Alignment.centerRight,
      end: Alignment.bottomLeft,
    );
    _facet(
      canvas,
      const [Offset(100, 24), Offset(100, 104), Offset(146, 92)],
      colors.sailShade,
      darker(colors.sailShade, 0.08),
    );
    canvas.drawPath(
      Path()
        ..moveTo(100, 24)
        ..lineTo(78, 98),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = colors.sailShade,
    );
    _facet(
      canvas,
      const [Offset(4, 70), Offset(100, 98), Offset(100, 152), Offset(50, 152)],
      colors.hull,
      Color.lerp(colors.hull, colors.hullShade, 0.62)!,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
    _facet(
      canvas,
      const [
        Offset(196, 70),
        Offset(100, 98),
        Offset(100, 152),
        Offset(150, 152),
      ],
      Color.lerp(colors.hull, colors.hullShade, 0.75)!,
      darker(colors.hullShade, 0.16),
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
    );
    final crease = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = colors.fold.withValues(alpha: 0.75);
    canvas
      ..drawLine(const Offset(5, 70.5), const Offset(100, 98.5), crease)
      ..drawLine(const Offset(100, 98.5), const Offset(100, 151), crease)
      ..drawLine(
        const Offset(8, 74),
        const Offset(74, 151),
        crease..color = colors.fold.withValues(alpha: 0.4),
      )
      ..drawLine(
        const Offset(192, 74),
        const Offset(126, 151),
        crease..color = darker(colors.hullShade, 0.2).withValues(alpha: 0.6),
      );
  }
}

class _BoatPainter extends CustomPainter {
  const _BoatPainter(this.colors);

  final BoatColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    BoatDrawing.draw(canvas, Offset.zero & size, colors);
  }

  @override
  bool shouldRepaint(_BoatPainter previous) {
    return previous.colors != colors;
  }
}
