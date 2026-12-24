import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../widgets/paper_boat.dart';
import 'sea_clock.dart';
import 'sea_look.dart';

class WaterFill extends StatelessWidget {
  const WaterFill({
    super.key,
    required this.share,
    required this.color,
    required this.deep,
    this.boat,
    this.boatWidth = 54,
    this.boatPlace = 0.76,
    this.lowest = 0.92,
    this.highest = 0.12,
  });

  final double share;
  final Color color;
  final Color deep;
  final BoatColors? boat;
  final double boatWidth;
  final double boatPlace;
  final double lowest;
  final double highest;

  @override
  Widget build(BuildContext context) {
    final clock = SeaClockScope.of(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          end: lowest + (highest - lowest) * share.clamp(0, 1).toDouble(),
        ),
        duration: AppMotion.grow,
        curve: AppMotion.arrive,
        builder: (context, level, child) {
          return CustomPaint(
            size: Size.infinite,
            painter: _WaterPainter(
              level: level,
              color: color,
              deep: deep,
              boat: boat,
              boatWidth: boatWidth,
              boatPlace: boatPlace,
              clock: clock,
            ),
          );
        },
      ),
    );
  }
}

class _WaterPainter extends CustomPainter {
  _WaterPainter({
    required this.level,
    required this.color,
    required this.deep,
    required this.boat,
    required this.boatWidth,
    required this.boatPlace,
    required this.clock,
  }) : super(repaint: clock);

  static const double _step = 14;

  final double level;
  final Color color;
  final Color deep;
  final BoatColors? boat;
  final double boatWidth;
  final double boatPlace;
  final SeaClock? clock;

  double _height(double x, double seconds, double phase) {
    return sin(x / 46 + seconds * 1.1 + phase) * 4.5 +
        sin(x / 23 - seconds * 0.8 + phase) * 1.8;
  }

  Path _surface(Size size, double base, double seconds, double phase) {
    final path = Path()..moveTo(0, base + _height(0, seconds, phase));
    for (var x = _step; x < size.width + _step; x += _step) {
      path.lineTo(x, base + _height(x, seconds, phase));
    }
    return path
      ..lineTo(size.width + _step, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = clock?.seconds ?? 0;
    final base = size.height * level;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawPath(
        _surface(size, base - 5, seconds, 2.2),
        Paint()..color = color.withValues(alpha: 0.45),
      );
    final colors = boat;
    if (colors != null) {
      final x = size.width * boatPlace;
      final height = boatWidth * PaperBoat.proportion;
      canvas
        ..save()
        ..translate(x, base + _height(x, seconds, 0) - height * 0.30)
        ..rotate(sin(seconds * 1.1 + 1) * 0.05);
      BoatDrawing.draw(
        canvas,
        Rect.fromCenter(center: Offset.zero, width: boatWidth, height: height),
        colors,
      );
      canvas.restore();
    }
    canvas
      ..drawPath(
        _surface(size, base, seconds, 0),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [color, deep],
              ).createShader(
                Rect.fromLTRB(0, base - 8, size.width, size.height + 8),
              ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_WaterPainter previous) {
    return previous.level != level ||
        previous.color != color ||
        previous.clock != clock;
  }
}
