import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/paper_boat.dart';
import 'paper_cut.dart';
import 'sea_clock.dart';
import 'sea_look.dart';
import 'sea_shapes.dart';

class CalmSeaLook {
  const CalmSeaLook({
    required this.sky,
    required this.light,
    required this.cloud,
    required this.waves,
    required this.crest,
    required this.water,
    required this.waterAhead,
    required this.island,
    required this.leaf,
  });

  static const CalmSeaLook _mint = CalmSeaLook(
    sky: [Color(0xFFDDF6EC), Color(0xFFB9E8D8)],
    light: Color(0x70FFFFFF),
    cloud: Color(0xFFFFFFFF),
    waves: [Color(0xFFA2DECB), Color(0xFF80CEB6), Color(0xFF5DBA9E)],
    crest: Color(0xC0F2FFFA),
    water: Color(0xFF3DC79F),
    waterAhead: Color(0xFFCDEFE3),
    island: Color(0xFFFFD98A),
    leaf: Color(0xFF12A06B),
  );

  static const CalmSeaLook _crimson = CalmSeaLook(
    sky: [Color(0xFF15080C), Color(0xFF3A101B)],
    light: Color(0x1AFF6B4A),
    cloud: Color(0xFF43131E),
    waves: [Color(0xFF56131F), Color(0xFF3E0D17), Color(0xFF270810)],
    crest: Color(0x80F6BD45),
    water: Color(0xFFC4222D),
    waterAhead: Color(0xFF47222B),
    island: Color(0xFFE0B06A),
    leaf: Color(0xFFF6BD45),
  );

  static CalmSeaLook of(Palette palette) {
    return palette.isDaydoshi ? _crimson : _mint;
  }

  final List<Color> sky;
  final Color light;
  final Color cloud;
  final List<Color> waves;
  final Color crest;
  final Color water;
  final Color waterAhead;
  final Color island;
  final Color leaf;
}

class LessonSea extends StatefulWidget {
  const LessonSea({super.key, required this.child});

  final Widget child;

  @override
  State<LessonSea> createState() {
    return _LessonSeaState();
  }
}

class _LessonSeaState extends State<LessonSea> {
  static const double _step = 160;
  static const double _sideRoom = 40;

  PaperCut? _cut;
  Palette? _palette;

  static double _bucketOf(double length) {
    return (length / _step).ceil() * _step;
  }

  PaperCut _cutFor(Size size, double ratio, Palette palette) {
    final wanted = Size(_bucketOf(size.width), _bucketOf(size.height));
    final current = _cut;
    if (current != null &&
        current.size == wanted &&
        current.ratio == ratio &&
        _palette == palette) {
      return current;
    }
    current?.dispose();
    _palette = palette;
    final look = CalmSeaLook.of(palette);
    return _cut = PaperCut(
      size: wanted,
      ratio: ratio,
      draw: (canvas, area) {
        _draw(canvas, area, look, palette);
      },
    );
  }

  void _draw(Canvas canvas, Size size, CalmSeaLook look, Palette palette) {
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: look.sky,
        ).createShader(area),
    );
    final light = Offset(size.width * 0.87, size.height * 0.34);
    for (final radius in const [210.0, 160.0, 112.0]) {
      canvas.drawCircle(light, radius, Paint()..color = look.light);
    }
    _drawCloud(canvas, look, palette, Offset(size.width * 0.05, 210), 20);
    _drawCloud(canvas, look, palette, Offset(size.width * 0.80, 330), 24);
    _drawCloud(canvas, look, palette, Offset(size.width * 0.16, 420), 14);
    const swells = [
      [Swell(230, 28), Swell(170, 18), Swell(260, 34)],
      [Swell(290, 34), Swell(220, 24), Swell(330, 42)],
      [Swell(360, 38), Swell(270, 26), Swell(410, 46)],
    ];
    const heights = [176.0, 118.0, 58.0];
    for (var index = 0; index < look.waves.length; index += 1) {
      _drawWave(
        canvas,
        size,
        look,
        palette,
        level: size.height - heights[index],
        swells: swells[index],
        color: look.waves[index],
      );
    }
    canvas.drawRect(area, PaperGrain.paint);
  }

  void _drawCloud(
    Canvas canvas,
    CalmSeaLook look,
    Palette palette,
    Offset place,
    double unit,
  ) {
    canvas
      ..save()
      ..translate(place.dx, place.dy);
    CutPaper.draw(
      canvas,
      SeaShapes.cloud(unit),
      fill: Paint()..color = look.cloud.withValues(alpha: 0.86),
      shade: palette.shade,
      shadeStrength: 0.12,
      fall: Offset(0, unit * 0.3),
      depth: unit * 0.4,
      grain: false,
    );
    canvas
      ..drawPath(
        SeaShapes.cloudCuts(unit),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.1
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(look.cloud, look.sky.last, 0.75)!,
      )
      ..restore();
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    CalmSeaLook look,
    Palette palette, {
    required double level,
    required List<Swell> swells,
    required Color color,
  }) {
    final shape = SeaShapes.wave(
      width: size.width + _sideRoom * 2,
      level: level,
      bottom: size.height + 10,
      swells: swells,
    ).shift(const Offset(-_sideRoom, 0));
    CutPaper.draw(
      canvas,
      shape,
      fill: Paint()..color = color,
      shade: palette.shade,
      shadeStrength: palette.isDaydoshi ? 0.4 : 0.16,
      depth: 9,
      fall: const Offset(0, -4),
      rim: look.crest,
      grain: false,
    );
    canvas
      ..save()
      ..clipPath(shape)
      ..drawPath(
        SeaShapes.waveCuts(
          width: size.width + _sideRoom * 2,
          level: level,
          swells: swells,
        ).shift(const Offset(-_sideRoom, 0)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = look.crest.withValues(alpha: 0.32),
      )
      ..restore();
  }

  @override
  void dispose() {
    _cut?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _BackdropPainter(_cutFor(size, ratio, palette)),
              ),
            ),
            widget.child,
          ],
        );
      },
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.cut);

  final PaperCut cut;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    cut.paint(
      canvas,
      Offset((size.width - cut.size.width) / 2, size.height - cut.size.height),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter previous) {
    return previous.cut != cut;
  }
}

class VoyageLine extends StatelessWidget {
  const VoyageLine({super.key, required this.share, this.height = 62});

  final double share;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final clock = SeaClockScope.of(context);
    return PaperSheet(
      color: palette.card,
      radius: height / 2,
      clips: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: share.clamp(0, 1).toDouble()),
            duration: AppMotion.grow,
            curve: AppMotion.travel,
            builder: (context, way, child) {
              return CustomPaint(
                painter: _VoyagePainter(
                  way: way,
                  look: CalmSeaLook.of(palette),
                  boat: BoatColors.of(palette),
                  flag: palette.seal,
                  clock: clock,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _VoyagePainter extends CustomPainter {
  _VoyagePainter({
    required this.way,
    required this.look,
    required this.boat,
    required this.flag,
    required this.clock,
  }) : super(repaint: clock);

  static const double _step = 10;
  static const double _boatWidth = 50;

  final double way;
  final CalmSeaLook look;
  final BoatColors boat;
  final Color flag;
  final SeaClock? clock;

  double _ripple(double x, double seconds) {
    return sin(x / 24 + seconds * 1.3) * 2.2 + sin(x / 11 - seconds) * 0.8;
  }

  Path _water(Size size, double base, double seconds) {
    final path = Path()..moveTo(0, base + _ripple(0, seconds));
    for (var x = _step; x <= size.width + _step; x += _step) {
      path.lineTo(x, base + _ripple(x, seconds));
    }
    return path
      ..lineTo(size.width + _step, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  void _paintIsland(Canvas canvas, Offset foot) {
    final hill = Path()
      ..moveTo(foot.dx - 42, foot.dy + 12)
      ..cubicTo(
        foot.dx - 22,
        foot.dy - 14,
        foot.dx + 16,
        foot.dy - 18,
        foot.dx + 44,
        foot.dy + 12,
      )
      ..close();
    canvas.drawPath(hill, Paint()..color = look.island);
    final trunk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF8A5A32);
    final crown = foot + const Offset(-13, -27);
    canvas.drawPath(
      Path()
        ..moveTo(foot.dx - 8, foot.dy - 5)
        ..quadraticBezierTo(foot.dx - 7, foot.dy - 17, crown.dx, crown.dy),
      trunk,
    );
    final leaf = Paint()..color = look.leaf;
    for (final angle in const [-2.7, -2.0, -1.1, -0.35, 0.35]) {
      canvas
        ..save()
        ..translate(crown.dx, crown.dy)
        ..rotate(angle)
        ..drawPath(
          Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(8, -6, 16, 2)
            ..quadraticBezierTo(8, 1, 0, 0)
            ..close(),
          leaf,
        )
        ..restore();
    }
    final pole = foot + const Offset(14, -8);
    canvas
      ..drawLine(
        pole,
        pole - const Offset(0, 24),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF8A5A32),
      )
      ..drawPath(
        Path()
          ..moveTo(pole.dx, pole.dy - 24)
          ..lineTo(pole.dx + 15, pole.dy - 19)
          ..lineTo(pole.dx, pole.dy - 13)
          ..close(),
        Paint()..color = flag,
      );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = clock?.seconds ?? 0;
    final base = size.height * 0.70;
    final boatX = 46 + (size.width - 186) * way;
    final water = _water(size, base, seconds);
    _paintIsland(canvas, Offset(size.width - 62, base));
    canvas
      ..drawPath(water, Paint()..color = look.waterAhead)
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, boatX, size.height))
      ..drawPath(water, Paint()..color = look.water)
      ..restore()
      ..save()
      ..translate(boatX, base + _ripple(boatX, seconds) - 11)
      ..rotate(sin(seconds * 1.3 + 0.6) * 0.05);
    BoatDrawing.draw(
      canvas,
      Rect.fromCenter(
        center: Offset.zero,
        width: _boatWidth,
        height: _boatWidth * PaperBoat.proportion,
      ),
      boat,
    );
    canvas
      ..restore()
      ..save()
      ..clipRect(Rect.fromLTRB(0, base + 7, size.width, size.height))
      ..drawPath(water, Paint()..color = look.waterAhead)
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, boatX, size.height))
      ..drawPath(water, Paint()..color = look.water)
      ..restore()
      ..restore();
  }

  @override
  bool shouldRepaint(_VoyagePainter previous) {
    return previous.way != way ||
        previous.look != look ||
        previous.clock != clock;
  }
}
