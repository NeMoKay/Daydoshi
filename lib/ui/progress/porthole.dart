import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../scene/paper_cut.dart';
import '../scene/sea_look.dart';
import '../scene/water_fill.dart';
import '../study_scope.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';

class Porthole extends StatelessWidget {
  const Porthole({
    super.key,
    required this.share,
    required this.child,
    this.size = 260,
  });

  static const double _rim = 17;

  final double share;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final look = SeaLook.of(palette, StudyScope.of(context).now);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: PaperShadow.of(palette, PaperDepth.lifted),
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(
          light: palette.highlight,
          deep: palette.paper(0).folder,
          shade: palette.shade,
        ),
        child: Padding(
          padding: const EdgeInsets.all(_rim - 3),
          child: ClipOval(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: look.sky,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WaterFill(
                    share: share,
                    color: look.waves[0],
                    deep: look.waves[2],
                    boat: look.boat,
                    boatWidth: size * 0.3,
                    boatPlace: 0.5,
                    lowest: 0.84,
                    highest: 0.52,
                  ),
                  Align(
                    alignment: const Alignment(0, -0.62),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: look.onSky),
                      child: child,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RimPainter extends CustomPainter {
  const _RimPainter({
    required this.light,
    required this.deep,
    required this.shade,
  });

  static const int _bolts = 10;

  final Color light;
  final Color deep;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final ring = Path.combine(
      PathOperation.difference,
      Path()..addOval(area),
      Path()..addOval(area.deflate(Porthole._rim)),
    );
    canvas
      ..drawCircle(
        area.center + const Offset(0, 3),
        size.width / 2 - Porthole._rim,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = shade.withValues(alpha: 0.26)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(
        ring,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, deep],
          ).createShader(area),
      );
    PaperGrain.cover(canvas, ring);
    for (var index = 0; index < _bolts; index += 1) {
      final angle = index * 2 * pi / _bolts + pi / _bolts;
      final place =
          area.center +
          Offset(cos(angle), sin(angle)) * (size.width / 2 - Porthole._rim / 2);
      canvas
        ..drawCircle(place, 3.6, Paint()..color = deep)
        ..drawCircle(
          place - const Offset(0.6, 0.8),
          2.4,
          Paint()..color = Color.lerp(light, Colors.white, 0.4)!,
        );
    }
  }

  @override
  bool shouldRepaint(_RimPainter previous) {
    return previous.light != light || previous.deep != deep;
  }
}
