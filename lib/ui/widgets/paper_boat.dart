import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class PaperBoat extends StatelessWidget {
  const PaperBoat({super.key, this.width = 150});

  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(width, width * 0.72),
        painter: _BoatPainter(
          sail: palette.isDaydoshi
              ? const Color(0xFF1A1214)
              : const Color(0xFFFFFFFF),
          sailShade: palette.isDaydoshi
              ? const Color(0xFF342628)
              : const Color(0xFFE4EDF4),
          hull: palette.isDaydoshi
              ? const Color(0xFFF6EEE6)
              : const Color(0xFFFF8F7A),
          hullShade: palette.isDaydoshi
              ? const Color(0xFFDCC9B4)
              : const Color(0xFFEE7460),
          flag: palette.highlight,
        ),
      ),
    );
  }
}

class _BoatPainter extends CustomPainter {
  const _BoatPainter({
    required this.sail,
    required this.sailShade,
    required this.hull,
    required this.hullShade,
    required this.flag,
  });

  final Color sail;
  final Color sailShade;
  final Color hull;
  final Color hullShade;
  final Color flag;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    Offset point(double x, double y) {
      return Offset(width * x, height * y);
    }

    void fill(List<Offset> points, Color color) {
      final path = Path()..addPolygon(points, true);
      final paint = Paint()
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = width * 0.015
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, paint);
      paint.style = PaintingStyle.stroke;
      canvas.drawPath(path, paint);
    }

    fill([point(0.5, 0.02), point(0.5, 0.17), point(0.66, 0.095)], flag);
    fill([point(0.5, 0.14), point(0.5, 0.62), point(0.24, 0.62)], sail);
    fill([point(0.5, 0.14), point(0.5, 0.62), point(0.76, 0.62)], sailShade);
    fill([
      point(0.03, 0.52),
      point(0.5, 0.66),
      point(0.5, 0.97),
      point(0.23, 0.97),
    ], hull);
    fill([
      point(0.97, 0.52),
      point(0.5, 0.66),
      point(0.5, 0.97),
      point(0.77, 0.97),
    ], hullShade);
  }

  @override
  bool shouldRepaint(_BoatPainter previous) {
    return previous.sail != sail || previous.hull != hull;
  }
}
