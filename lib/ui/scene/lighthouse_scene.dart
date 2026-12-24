import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';
import 'paper_cut.dart';
import 'sea_clock.dart';
import 'sea_look.dart';
import 'sea_shapes.dart';

class LighthouseScene extends StatelessWidget {
  const LighthouseScene({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = SeaLook.nightOf(Palette.of(context));
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _NightPainter(look))),
        RepaintBoundary(
          child: CustomPaint(
            painter: _BeamPainter(look, SeaClockScope.of(context)),
          ),
        ),
        RepaintBoundary(child: CustomPaint(painter: _TowerPainter(look))),
        child,
      ],
    );
  }
}

class _Tower {
  const _Tower(this.size);

  static const double _lampRoom = 52;

  final Size size;

  double get height {
    return min(size.height * 0.56, 330);
  }

  Offset get foot {
    return Offset(size.width - 176, size.height * 0.80);
  }

  Offset get top {
    return foot - Offset(0, height);
  }

  Offset get lamp {
    return top - const Offset(0, _lampRoom / 2);
  }
}

class _NightPainter extends CustomPainter {
  const _NightPainter(this.look);

  final SeaLook look;

  void _paintCloud(Canvas canvas, Offset place, double unit) {
    canvas
      ..save()
      ..translate(place.dx, place.dy);
    CutPaper.draw(
      canvas,
      SeaShapes.cloud(unit),
      fill: Paint()..color = look.cloud,
      shade: look.shade,
      shadeStrength: 0.24,
      fall: Offset(0, unit * 0.28),
      depth: unit * 0.4,
      rim: Colors.white.withValues(alpha: 0.14),
    );
    canvas
      ..drawPath(
        SeaShapes.cloudCuts(unit),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.11
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(look.cloud, look.sky.first, 0.6)!,
      )
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: look.sky,
          stops: const [0, 0.55, 1],
        ).createShader(area),
    );
    final random = Random(4);
    for (var index = 0; index < size.width / 17; index += 1) {
      final place = Offset(
        random.nextDouble() * size.width,
        pow(random.nextDouble(), 1.5) * size.height * 0.62,
      );
      canvas.drawPath(
        SeaShapes.star(place, 1.6 + random.nextDouble() * 5),
        Paint()
          ..color = look.light.withValues(
            alpha: 0.28 + random.nextDouble() * 0.6,
          ),
      );
    }
    _paintCloud(canvas, Offset(size.width * 0.52, size.height * 0.16), 15);
    _paintCloud(canvas, Offset(size.width * 0.60, size.height * 0.46), 20);
    _paintCloud(canvas, Offset(size.width * 0.30, size.height * 0.62), 13);
    canvas.drawRect(area, PaperGrain.paint);
  }

  @override
  bool shouldRepaint(_NightPainter previous) {
    return previous.look != look;
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter(this.look, this.clock) : super(repaint: clock);

  static const double _spread = 0.095;
  static const double _tilt = 0.16;

  final SeaLook look;
  final SeaClock? clock;

  void _paintBeam(Canvas canvas, Offset lamp, double angle, double length) {
    final reach = Offset(cos(angle), sin(angle)) * length;
    final side = Offset(-sin(angle), cos(angle)) * length * _spread;
    final beam = Path()
      ..moveTo(lamp.dx, lamp.dy - 7)
      ..lineTo((lamp + reach + side).dx, (lamp + reach + side).dy)
      ..lineTo((lamp + reach - side).dx, (lamp + reach - side).dy)
      ..lineTo(lamp.dx, lamp.dy + 7)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = RadialGradient(
          colors: [
            look.light.withValues(alpha: 0.62),
            look.light.withValues(alpha: 0.2),
            look.light.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: lamp, radius: length)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final lamp = _Tower(size).lamp;
    final seconds = clock?.seconds ?? 0;
    final angle = pi - _tilt + sin(seconds * 0.32) * 0.17;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _paintBeam(canvas, lamp, angle, size.width * 0.86);
    _paintBeam(canvas, lamp, angle + pi, size.width * 0.5);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BeamPainter previous) {
    return previous.look != look || previous.clock != clock;
  }
}

class _TowerPainter extends CustomPainter {
  const _TowerPainter(this.look);

  static const double _footWidth = 104;
  static const double _topWidth = 62;
  static const int _stripes = 6;
  static const List<List<Swell>> _swells = [
    [Swell(196, 27), Swell(150, 18), Swell(224, 33)],
    [Swell(246, 34), Swell(188, 22), Swell(278, 40)],
    [Swell(318, 30), Swell(236, 20), Swell(352, 36)],
  ];

  final SeaLook look;

  void _draw(Canvas canvas, Path shape, Color color, {double depth = 5}) {
    CutPaper.draw(
      canvas,
      shape,
      fill: Paint()..color = color,
      shade: look.shade,
      shadeStrength: 0.34,
      depth: depth,
      fall: const Offset(0, 2),
      rim: Colors.white.withValues(alpha: 0.16),
    );
  }

  void _paintGlow(Canvas canvas, Offset lamp) {
    for (final ring in const [(96.0, 0.13), (64.0, 0.2), (40.0, 0.3)]) {
      canvas.drawCircle(
        lamp,
        ring.$1,
        Paint()..color = look.light.withValues(alpha: ring.$2),
      );
    }
  }

  void _paintBody(Canvas canvas, _Tower tower) {
    final foot = tower.foot;
    double widthAt(double share) {
      return _footWidth + (_topWidth - _footWidth) * share;
    }

    for (var index = 0; index < _stripes; index += 1) {
      final low = index / _stripes;
      final high = (index + 1) / _stripes;
      final bottom = foot.dy - tower.height * low;
      final top = foot.dy - tower.height * high;
      final stripe = Path()
        ..moveTo(foot.dx - widthAt(low) / 2, bottom)
        ..lineTo(foot.dx - widthAt(high) / 2, top)
        ..lineTo(foot.dx + widthAt(high) / 2, top)
        ..lineTo(foot.dx + widthAt(low) / 2, bottom)
        ..close();
      _draw(
        canvas,
        stripe,
        index.isEven ? look.boat.hull : look.boat.sail,
        depth: 3,
      );
    }
    final shadow = Path()
      ..moveTo(foot.dx + _footWidth * 0.12, foot.dy)
      ..lineTo(foot.dx + _topWidth * 0.12, tower.top.dy)
      ..lineTo(foot.dx + _topWidth / 2, tower.top.dy)
      ..lineTo(foot.dx + _footWidth / 2, foot.dy)
      ..close();
    canvas.drawPath(shadow, Paint()..color = look.shade.withValues(alpha: 0.2));
    for (final share in const [0.32, 0.58, 0.82]) {
      final center = foot - Offset(6, tower.height * share);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromCenter(center: center, width: 15, height: 24),
          topLeft: const Radius.circular(8),
          topRight: const Radius.circular(8),
        ),
        Paint()..color = look.light,
      );
    }
  }

  void _paintHead(Canvas canvas, _Tower tower) {
    final top = tower.top;
    final lamp = tower.lamp;
    _paintGlow(canvas, lamp);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: lamp, width: 42, height: 50),
        const Radius.circular(6),
      ),
      Paint()..color = Color.lerp(look.light, Colors.white, 0.45)!,
    );
    final frame = Paint()
      ..strokeWidth = 4
      ..color = look.boat.inside;
    for (final shift in const [-21.0, 0.0, 21.0]) {
      canvas.drawLine(
        lamp + Offset(shift, -25),
        lamp + Offset(shift, 25),
        frame,
      );
    }
    _draw(
      canvas,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: top, width: 92, height: 14),
          const Radius.circular(5),
        ),
      ),
      look.boat.inside,
    );
    final eaves = lamp.dy - 25;
    _draw(
      canvas,
      Path()
        ..moveTo(lamp.dx - 40, eaves + 4)
        ..quadraticBezierTo(lamp.dx - 14, eaves - 10, lamp.dx, eaves - 42)
        ..quadraticBezierTo(lamp.dx + 14, eaves - 10, lamp.dx + 40, eaves + 4)
        ..close(),
      look.boat.hullShade,
    );
    canvas.drawCircle(
      Offset(lamp.dx, eaves - 45),
      5,
      Paint()..color = look.boat.flag,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final tower = _Tower(size);
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _drawWave(canvas, size, 0, 0.80);
    _draw(
      canvas,
      SeaShapes.peak(
        center: tower.foot.dx + 6,
        base: size.height * 0.92,
        width: 420,
        height: size.height * 0.17,
        lean: -0.05,
      ),
      Color.lerp(look.mountains.last, look.shade, 0.35)!,
      depth: 8,
    );
    _paintBody(canvas, tower);
    _paintHead(canvas, tower);
    _drawWave(canvas, size, 1, 0.885);
    _drawWave(canvas, size, 2, 0.965);
    canvas.restore();
  }

  void _drawWave(Canvas canvas, Size size, int index, double level) {
    final shift = -70.0 * (index + 1);
    final height = size.height * level;
    final width = size.width + 400;
    CutPaper.draw(
      canvas,
      SeaShapes.wave(
        width: width,
        level: height,
        bottom: size.height + 20,
        swells: _swells[index],
      ).shift(Offset(shift, 0)),
      fill: Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(look.waves[index], Colors.white, 0.08)!,
            look.waves[index],
          ],
        ).createShader(Rect.fromLTRB(0, height - 40, size.width, size.height)),
      shade: look.shade,
      shadeStrength: 0.3,
      depth: 9,
      rim: look.crest.withValues(alpha: 0.4),
    );
    canvas.drawPath(
      SeaShapes.waveCuts(
        width: width,
        level: height,
        swells: _swells[index],
      ).shift(Offset(shift, 0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = look.crest.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_TowerPainter previous) {
    return previous.look != look;
  }
}
