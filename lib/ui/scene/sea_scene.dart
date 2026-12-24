import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../widgets/paper_boat.dart';
import 'paper_cut.dart';
import 'sea_clock.dart';
import 'sea_look.dart';
import 'sea_shapes.dart';
import 'word_kite.dart';

class SeaGeometry {
  SeaGeometry(
    this.size, {
    required double textWidth,
    double textShare = 0.5,
    double? boatShare,
    this.kites = const [],
  }) {
    final left = min(textWidth, size.width * textShare);
    final room = size.width - left - 24;
    final width = min(room, _widestStage);
    stage = Rect.fromLTWH(left + (room - width) / 2, 0, width, size.height);
    boatWidth = boatShare == null
        ? (width * 0.40).clamp(150, 236).toDouble()
        : width * boatShare;
  }

  static const double _widestStage = 660;
  static const double _sideRoom = 26;
  static const List<Offset> _kites = [
    Offset(0.13, 0.545),
    Offset(0.225, 0.235),
    Offset(0.535, 0.175),
    Offset(0.80, 0.325),
    Offset(0.905, 0.60),
  ];
  static const List<double> _tilts = [-0.10, -0.06, 0.03, 0.06, 0.10];

  final Size size;
  final List<double> kites;
  late final Rect stage;
  late final double boatWidth;

  double get waterline {
    return size.height * 0.84;
  }

  Offset boatCenter(double seconds, Offset pointer) {
    return Offset(
      stage.left + stage.width * 0.52 + pointer.dx * 12,
      waterline -
          boatWidth * PaperBoat.proportion * 0.42 +
          sin(seconds * 1.15) * 5,
    );
  }

  double boatTilt(double seconds) {
    return sin(seconds * 1.15 + 0.9) * 0.035;
  }

  Offset mastTop(double seconds, Offset pointer) {
    final tilt = boatTilt(seconds);
    final height = boatWidth * PaperBoat.proportion;
    final arm = Offset(0, (BoatDrawing.mast.dy - 0.5) * height);
    return boatCenter(seconds, pointer) +
        Offset(-sin(tilt) * arm.dy, cos(tilt) * arm.dy);
  }

  Offset kiteCenter(int index, double seconds, Offset pointer) {
    final place = _kites[index];
    final phase = index * 1.7;
    final half = kites[index] / 2;
    final x = (stage.left + stage.width * place.dx)
        .clamp(stage.left + half - 8, size.width - half - _sideRoom)
        .toDouble();
    return Offset(
      x + sin(seconds * 0.7 + phase) * 6 + pointer.dx * (16 + index * 2),
      size.height * place.dy + cos(seconds * 0.9 + phase) * 5 + pointer.dy * 6,
    );
  }

  double kiteTilt(int index, double seconds) {
    return _tilts[index] + sin(seconds * 0.8 + index * 1.7) * 0.028;
  }
}

class SeaScene extends StatefulWidget {
  const SeaScene({
    super.key,
    required this.height,
    required this.look,
    required this.textWidth,
    required this.child,
    this.textShare = 0.5,
    this.ground,
    this.boatShare,
    this.words = const [],
    this.onWord,
  });

  final double height;
  final SeaLook look;
  final Color? ground;
  final double? boatShare;
  final double textWidth;
  final double textShare;
  final List<Word> words;
  final ValueChanged<Word>? onWord;
  final Widget child;

  @override
  State<SeaScene> createState() {
    return _SeaSceneState();
  }
}

class _SeaSceneState extends State<SeaScene> {
  _Scenery? _scenery;

  _Scenery _sceneryFor(Size size, double ratio) {
    final current = _scenery;
    if (current != null &&
        current.fits(size, widget.look, widget.ground, ratio)) {
      return current;
    }
    current?.dispose();
    return _scenery = _Scenery(
      size: size,
      look: widget.look,
      ground: widget.ground,
      ratio: ratio,
    );
  }

  @override
  void dispose() {
    _scenery?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clock = SeaClockScope.of(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, widget.height);
          final geometry = SeaGeometry(
            size,
            textWidth: widget.textWidth,
            textShare: widget.textShare,
            boatShare: widget.boatShare,
            kites: [for (final word in widget.words) WordKite.widthOf(word)],
          );
          return ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _SeaPainter(
                      scenery: _sceneryFor(size, ratio),
                      geometry: geometry,
                      clock: clock,
                    ),
                  ),
                ),
                for (var index = 0; index < widget.words.length; index += 1)
                  _KitePlace(
                    index: index,
                    geometry: geometry,
                    clock: clock,
                    child: WordKite(
                      word: widget.words[index],
                      index: index,
                      glows: widget.look.isNight,
                      onPressed: () {
                        widget.onWord?.call(widget.words[index]);
                      },
                    ),
                  ),
                widget.child,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _KitePlace extends StatelessWidget {
  const _KitePlace({
    required this.index,
    required this.geometry,
    required this.clock,
    required this.child,
  });

  final int index;
  final SeaGeometry geometry;
  final SeaClock? clock;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = geometry.kiteCenter(index, 0, Offset.zero);
    final clock = this.clock;
    final kite = RepaintBoundary(child: child);
    return Positioned(
      left: still.dx,
      top: still.dy,
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: clock == null
            ? Transform.rotate(angle: geometry.kiteTilt(index, 0), child: kite)
            : AnimatedBuilder(
                animation: clock,
                child: kite,
                builder: (context, kite) {
                  final moved = geometry.kiteCenter(
                    index,
                    clock.seconds,
                    clock.pointer,
                  );
                  return Transform.translate(
                    offset: moved - still,
                    child: Transform.rotate(
                      angle: geometry.kiteTilt(index, clock.seconds),
                      child: kite,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _WaveBand {
  const _WaveBand({
    required this.level,
    required this.swells,
    required this.speed,
    required this.reach,
    required this.sway,
  });

  final double level;
  final List<Swell> swells;
  final double speed;
  final double reach;
  final double sway;
}

class _Cloud {
  const _Cloud(this.place, this.unit, this.speed, this.reach);

  final Offset place;
  final double unit;
  final double speed;
  final double reach;
}

class _Scenery {
  _Scenery({
    required this.size,
    required this.look,
    required this.ground,
    required this.ratio,
  }) : width = _bucketOf(size.width) {
    final height = size.height;
    sky = PaperCut(size: Size(width, height), ratio: ratio, draw: _drawSky);
    light = PaperCut(
      size: const Size.square(_lightSide),
      ratio: ratio,
      draw: _drawLight,
    );
    mountains = [
      PaperCut(
        size: Size(width + _overlap * 2, height),
        ratio: ratio,
        draw: _drawFarMountains,
      ),
      PaperCut(
        size: Size(width + _overlap * 2, height),
        ratio: ratio,
        draw: _drawNearMountains,
      ),
    ];
    cloudCuts = [
      for (final cloud in clouds)
        PaperCut(
          size: Size(cloud.unit * 8.6, cloud.unit * 4.4),
          ratio: ratio,
          draw: (canvas, size) {
            _drawCloud(canvas, cloud.unit);
          },
        ),
    ];
    waves = [
      for (var index = 0; index < bands.length; index += 1)
        PaperCut(
          size: Size(
            width + SeaShapes.periodOf(bands[index].swells),
            height * (1 - bands[index].level) + _waveRoom,
          ),
          ratio: ratio,
          draw: (canvas, size) {
            _drawWave(canvas, size, index);
          },
        ),
    ];
    lantern = PaperCut(
      size: const Size(88, 96),
      ratio: ratio,
      draw: _drawSmallLantern,
    );
  }

  static const double _bucket = 160;
  static const double _overlap = 40;
  static const double _lightSide = 300;
  static const double _waveRoom = 90;

  static const List<_WaveBand> bands = [
    _WaveBand(
      level: 0.70,
      swells: [Swell(150, 20), Swell(118, 13), Swell(172, 25)],
      speed: 5,
      reach: 5,
      sway: 2,
    ),
    _WaveBand(
      level: 0.775,
      swells: [Swell(196, 29), Swell(150, 19), Swell(224, 35)],
      speed: 9,
      reach: 10,
      sway: 3,
    ),
    _WaveBand(
      level: 0.86,
      swells: [Swell(246, 38), Swell(188, 25), Swell(278, 45)],
      speed: 14,
      reach: 18,
      sway: 4,
    ),
    _WaveBand(
      level: 0.965,
      swells: [Swell(318, 32), Swell(236, 20), Swell(352, 38)],
      speed: 10,
      reach: 26,
      sway: 0,
    ),
  ];

  static const List<_Cloud> clouds = [
    _Cloud(Offset(0.05, 0.60), 15, 3.2, 6),
    _Cloud(Offset(0.42, 0.10), 13, 2.2, 5),
    _Cloud(Offset(0.70, 0.42), 20, 4.4, 10),
    _Cloud(Offset(0.93, 0.13), 15, 2.8, 7),
  ];

  static double _bucketOf(double width) {
    return (width / _bucket).ceil() * _bucket;
  }

  final Size size;
  final SeaLook look;
  final Color? ground;
  final double ratio;
  final double width;
  late final PaperCut sky;
  late final PaperCut light;
  late final PaperCut lantern;
  late final List<PaperCut> mountains;
  late final List<PaperCut> cloudCuts;
  late final List<PaperCut> waves;

  bool fits(Size size, SeaLook look, Color? ground, double ratio) {
    return width == _bucketOf(size.width) &&
        this.size.height == size.height &&
        this.look == look &&
        this.ground == ground &&
        this.ratio == ratio;
  }

  void dispose() {
    for (final cut in [
      sky,
      light,
      lantern,
      ...mountains,
      ...cloudCuts,
      ...waves,
    ]) {
      cut.dispose();
    }
  }

  void _drawSky(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final horizon = Rect.fromLTWH(0, 0, size.width, size.height * 0.78);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: look.sky,
          stops: const [0, 0.55, 1],
        ).createShader(horizon),
    );
    if (look.isNight) {
      final random = Random(11);
      for (var index = 0; index < size.width / 26; index += 1) {
        final place = Offset(
          random.nextDouble() * size.width,
          pow(random.nextDouble(), 1.6) * size.height * 0.5,
        );
        canvas.drawPath(
          SeaShapes.star(place, 1.6 + random.nextDouble() * 4.6),
          Paint()
            ..color = look.light.withValues(
              alpha: 0.3 + random.nextDouble() * 0.6,
            ),
        );
      }
    }
    canvas.drawRect(area, PaperGrain.paint);
  }

  void _drawLight(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (final ring in const [(138.0, 0.10), (106.0, 0.16), (78.0, 0.24)]) {
      canvas.drawCircle(
        center,
        ring.$1,
        Paint()..color = look.light.withValues(alpha: ring.$2),
      );
    }
    final disc = Path()..addOval(Rect.fromCircle(center: center, radius: 54));
    CutPaper.draw(
      canvas,
      disc,
      fill: Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 1.1,
          colors: [Color.lerp(look.light, Colors.white, 0.5)!, look.light],
        ).createShader(disc.getBounds()),
      shade: look.shade,
      shadeStrength: 0.16,
      fall: const Offset(0, 5),
      depth: 9,
      rim: Colors.white.withValues(alpha: 0.4),
    );
  }

  void _drawPeaks(
    Canvas canvas,
    Size size, {
    required int seed,
    required Color color,
    required double level,
    required double tallest,
    required double widest,
    required double step,
  }) {
    final random = Random(seed);
    final base = size.height * 0.80;
    final haze = Color.lerp(color, look.sky.last, 0.55)!;
    for (var x = -widest * 0.2; x < size.width + widest; x += step) {
      final share = 0.45 + random.nextDouble() * 0.55;
      final height = tallest * share;
      final width = widest * (0.62 + random.nextDouble() * 0.5);
      final top = size.height * level - height;
      final peak = SeaShapes.peak(
        center: x + (random.nextDouble() - 0.5) * step * 0.7,
        base: base,
        width: width,
        height: base - top,
        lean: (random.nextDouble() - 0.5) * 0.5,
      );
      CutPaper.draw(
        canvas,
        peak,
        fill: Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, haze],
          ).createShader(Rect.fromLTRB(0, top, size.width, base)),
        shade: look.shade,
        shadeStrength: 0.13,
        depth: 7,
        rim: Colors.white.withValues(alpha: 0.16),
      );
    }
  }

  void _drawFarMountains(Canvas canvas, Size size) {
    _drawPeaks(
      canvas,
      size,
      seed: 5,
      color: look.mountains.first,
      level: 0.72,
      tallest: size.height * 0.34,
      widest: 210,
      step: 118,
    );
  }

  void _drawNearMountains(Canvas canvas, Size size) {
    _drawPeaks(
      canvas,
      size,
      seed: 23,
      color: look.mountains.last,
      level: 0.74,
      tallest: size.height * 0.20,
      widest: 190,
      step: 136,
    );
  }

  void _drawCloud(Canvas canvas, double unit) {
    canvas.translate(unit * 0.6, unit * 0.6);
    final shape = SeaShapes.cloud(unit);
    final area = shape.getBounds();
    CutPaper.draw(
      canvas,
      shape,
      fill: Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [look.cloud, Color.lerp(look.cloud, look.sky[1], 0.35)!],
        ).createShader(area),
      shade: look.shade,
      shadeStrength: 0.18,
      fall: Offset(0, unit * 0.28),
      depth: unit * 0.4,
      rim: Colors.white.withValues(alpha: look.isNight ? 0.14 : 0.8),
    );
    canvas.drawPath(
      SeaShapes.cloudCuts(unit),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.11
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(look.cloud, look.sky.first, 0.6)!,
    );
  }

  void _drawWave(Canvas canvas, Size size, int index) {
    final band = bands[index];
    final ground = this.ground;
    final isLast = index == bands.length - 1;
    final isGround = isLast && ground != null;
    final color = isLast
        ? ground ?? Color.lerp(look.waves.last, look.shade, 0.3)!
        : look.waves[index];
    final shape = SeaShapes.wave(
      width: size.width,
      level: _waveRoom,
      bottom: size.height + 8,
      swells: band.swells,
    );
    final deep = isGround ? color : Color.lerp(color, look.shade, 0.26)!;
    CutPaper.draw(
      canvas,
      shape,
      fill: Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, deep],
        ).createShader(Rect.fromLTWH(0, 40, size.width, size.height - 40)),
      shade: look.shade,
      shadeStrength: 0.36,
      depth: 10,
      fall: const Offset(0, -5),
      rim: (isGround ? Colors.white : look.crest).withValues(
        alpha: isGround && look.isNight ? 0.05 : 0.55,
      ),
      grain: !isGround,
    );
    if (isGround) {
      return;
    }
    canvas
      ..save()
      ..clipPath(shape)
      ..drawPath(
        SeaShapes.waveCuts(
          width: size.width,
          level: _waveRoom,
          swells: band.swells,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = look.crest.withValues(alpha: 0.42),
      )
      ..restore();
  }

  void _drawSmallLantern(Canvas canvas, Size size) {
    final body = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 17,
      height: 22,
    );
    canvas.drawCircle(
      body.center,
      17,
      Paint()
        ..color = const Color(0xFFFFA24D).withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawPath(
      SeaShapes.lantern(body),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.4),
          colors: [Color(0xFFFFE3A0), Color(0xFFFF8A3D)],
        ).createShader(body),
    );
  }
}

class _SeaPainter extends CustomPainter {
  _SeaPainter({
    required this.scenery,
    required this.geometry,
    required this.clock,
  }) : super(repaint: clock);

  static const double _seam = 3;
  static const List<Offset> _farLanterns = [
    Offset(0.04, 0.9),
    Offset(0.22, 0.4),
    Offset(0.38, 0.1),
    Offset(0.55, 0.7),
    Offset(0.71, 0.3),
    Offset(0.87, 0.0),
    Offset(0.98, 0.55),
  ];

  final _Scenery scenery;
  final SeaGeometry geometry;
  final SeaClock? clock;

  @override
  void paint(Canvas canvas, Size size) {
    final seconds = clock?.seconds ?? 0;
    final pointer = clock?.pointer ?? Offset.zero;
    final look = scenery.look;
    scenery.sky.paint(canvas, Offset.zero);
    final stage = geometry.stage;
    scenery.light.paint(
      canvas,
      Offset(
        stage.left + stage.width * look.lightPlace.dx - 150 - pointer.dx * 3,
        size.height * look.lightPlace.dy - 150 - pointer.dy * 2,
      ),
    );
    if (look.isNight) {
      _paintLanterns(canvas, size, seconds, pointer);
    }
    scenery.mountains.first.paint(canvas, Offset(-40 + pointer.dx * 3, 0));
    _paintClouds(canvas, size, seconds, pointer);
    scenery.mountains.last.paint(canvas, Offset(-40 + pointer.dx * 5, 0));
    _paintWave(canvas, size, 0, seconds, pointer);
    _paintWave(canvas, size, 1, seconds, pointer);
    _paintStrings(canvas, seconds, pointer);
    _paintBoat(canvas, seconds, pointer);
    _paintWave(canvas, size, 2, seconds, pointer);
    _paintWave(canvas, size, 3, seconds, pointer);
    final ground = scenery.ground;
    if (ground != null) {
      canvas.drawRect(
        Rect.fromLTRB(0, size.height - _seam, size.width, size.height + _seam),
        Paint()..color = ground,
      );
    }
  }

  void _paintLanterns(
    Canvas canvas,
    Size size,
    double seconds,
    Offset pointer,
  ) {
    final climb = size.height * 0.8;
    for (var index = 0; index < _farLanterns.length; index += 1) {
      final place = _farLanterns[index];
      final way = (place.dy + seconds * (0.008 + index * 0.0009)) % 1;
      scenery.lantern.paint(
        canvas,
        Offset(
          geometry.stage.left +
              geometry.stage.width * place.dx +
              sin(seconds * 0.4 + index) * 9 +
              pointer.dx * 4 -
              44,
          size.height * 0.70 - climb * way - 48,
        ),
      );
    }
  }

  void _paintClouds(Canvas canvas, Size size, double seconds, Offset pointer) {
    for (var index = 0; index < _Scenery.clouds.length; index += 1) {
      final cloud = _Scenery.clouds[index];
      final cut = scenery.cloudCuts[index];
      final way = size.width + cut.size.width * 2;
      final x =
          (size.width * cloud.place.dx +
                  cut.size.width +
                  seconds * cloud.speed) %
              way -
          cut.size.width;
      cut.paint(
        canvas,
        Offset(
          x + pointer.dx * cloud.reach,
          size.height * cloud.place.dy + pointer.dy * 3,
        ),
      );
    }
  }

  void _paintWave(
    Canvas canvas,
    Size size,
    int index,
    double seconds,
    Offset pointer,
  ) {
    final band = _Scenery.bands[index];
    final period = SeaShapes.periodOf(band.swells);
    final shift = (seconds * band.speed + pointer.dx * band.reach) % period;
    scenery.waves[index].paint(
      canvas,
      Offset(
        shift - period,
        size.height * band.level -
            _Scenery._waveRoom +
            sin(seconds * 0.8 + index * 1.4) * band.sway,
      ),
    );
  }

  void _paintStrings(Canvas canvas, double seconds, Offset pointer) {
    final mast = geometry.mastTop(seconds, pointer);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = scenery.look.onSky.withValues(alpha: 0.42);
    for (var index = 0; index < geometry.kites.length; index += 1) {
      final kite = geometry.kiteCenter(index, seconds, pointer);
      final middle = Offset.lerp(mast, kite, 0.5)! + const Offset(0, 16);
      canvas.drawPath(
        Path()
          ..moveTo(mast.dx, mast.dy)
          ..quadraticBezierTo(middle.dx, middle.dy, kite.dx, kite.dy),
        paint,
      );
    }
  }

  void _paintBoat(Canvas canvas, double seconds, Offset pointer) {
    final center = geometry.boatCenter(seconds, pointer);
    final width = geometry.boatWidth;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(geometry.boatTilt(seconds));
    BoatDrawing.draw(
      canvas,
      Rect.fromCenter(
        center: Offset.zero,
        width: width,
        height: width * PaperBoat.proportion,
      ),
      scenery.look.boat,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SeaPainter previous) {
    return previous.scenery != scenery ||
        previous.clock != clock ||
        !listEquals(previous.geometry.kites, geometry.kites) ||
        previous.geometry.size != geometry.size;
  }
}
