import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../scene/paper_cut.dart';
import '../scene/sea_look.dart';
import '../scene/sea_shapes.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/folder_colors.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/paper_boat.dart';
import '../widgets/pressable.dart';

class VoyageMap extends StatelessWidget {
  const VoyageMap({
    super.key,
    required this.selectedLevel,
    required this.onSelect,
  });

  static const double height = 350;
  static const double islandSize = 146;
  static const double labelHeight = 32;
  static const double boatWidth = 58;
  static const List<String> signs = ['一', '二', '三', '四', '五'];

  final int selectedLevel;
  final ValueChanged<int> onSelect;

  static double positionOf(num level) {
    return level / StudyController.levels.length;
  }

  static Offset routePoint(double position, Size size) {
    final wave = cos(position * StudyController.levels.length * pi);
    return Offset(
      size.width * (0.045 + 0.865 * position),
      size.height * (0.475 + 0.165 * wave),
    );
  }

  static double _boatPosition(StudyController controller) {
    final target = controller.settings.targetLevel;
    final share = controller.levelProgress(target).share;
    return positionOf(target - 1 + 0.36 + share * 0.28);
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    return PaperSheet(
      radius: 34,
      clips: true,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, height);
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _ChartPainter(
                        palette: palette,
                        boat: _boatPosition(controller),
                      ),
                    ),
                  ),
                ),
                for (final level in StudyController.levels)
                  _place(context, controller, level, size),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _place(
    BuildContext context,
    StudyController controller,
    int level,
    Size size,
  ) {
    final center = routePoint(positionOf(level), size);
    return Positioned(
      left: center.dx - islandSize / 2,
      top: center.dy - islandSize / 2,
      width: islandSize,
      height: islandSize + labelHeight,
      child: _Island(
        progress: controller.levelProgress(level),
        selected: level == selectedLevel,
        ahead: level > controller.settings.targetLevel,
        onPressed: () {
          onSelect(level);
        },
      ),
    );
  }
}

class _Island extends StatelessWidget {
  const _Island({
    required this.progress,
    required this.selected,
    required this.ahead,
    required this.onPressed,
  });

  final LevelProgress progress;
  final bool selected;
  final bool ahead;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final percent = (progress.share * 100).floor();
    return Pressable(
      semanticLabel: 'HSK ${progress.level}, $percent процентов',
      selected: selected,
      color: Colors.transparent,
      radius: 40,
      onPressed: onPressed,
      child: ExcludeSemantics(
        child: Column(
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: const Size.square(VoyageMap.islandSize),
                painter: _IslandPainter(
                  level: progress.level,
                  paper: palette.paper(progress.level - 1),
                  shade: palette.shade,
                  haze: palette.isDaydoshi
                      ? ChartColors.of(palette).deep
                      : Colors.white,
                  ahead: ahead,
                  complete: progress.share >= 1,
                  flag: palette.seal,
                ),
              ),
            ),
            Container(
              height: VoyageMap.labelHeight,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: selected ? palette.strong : palette.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: PaperShadow.of(palette, PaperDepth.low),
              ),
              child: Center(
                widthFactor: 1,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'HSK ${progress.level}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: '  $percent%'),
                    ],
                  ),
                  style: AppText.muted(context).copyWith(
                    height: 1.1,
                    color: selected ? palette.onStrong : palette.text,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChartColors {
  const ChartColors({
    required this.light,
    required this.deep,
    required this.line,
  });

  static const ChartColors _mint = ChartColors(
    light: Color(0xFFB9EEDF),
    deep: Color(0xFF6FD3BA),
    line: Color(0xFF0B5A4C),
  );

  static const ChartColors _crimson = ChartColors(
    light: Color(0xFF7A1826),
    deep: Color(0xFF330A14),
    line: Color(0xFFF6BD45),
  );

  static ChartColors of(Palette palette) {
    return palette.isDaydoshi ? _crimson : _mint;
  }

  final Color light;
  final Color deep;
  final Color line;
}

class IslandShape {
  const IslandShape._();

  static const int _points = 40;

  static Path blob(Offset center, double radius, int seed) {
    final random = Random(seed);
    final ripples = [
      for (var order = 2; order <= 5; order += 1)
        (
          order: order,
          reach: 0.16 / order * (0.5 + random.nextDouble()),
          phase: random.nextDouble() * 2 * pi,
        ),
    ];
    final points = <Offset>[];
    for (var index = 0; index < _points; index += 1) {
      final angle = index / _points * 2 * pi;
      final reach = ripples.fold(1.0, (sum, ripple) {
        return sum + ripple.reach * sin(ripple.order * angle + ripple.phase);
      });
      points.add(
        center +
            Offset(cos(angle) * radius * reach, sin(angle) * radius * reach),
      );
    }
    Offset middle(int index) {
      return Offset.lerp(
        points[index % _points],
        points[(index + 1) % _points],
        0.5,
      )!;
    }

    final path = Path()..moveTo(middle(0).dx, middle(0).dy);
    for (var index = 1; index <= _points; index += 1) {
      final corner = points[index % _points];
      final end = middle(index);
      path.quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
    }
    return path..close();
  }

  static int seedOf(int level) {
    return const [11, 29, 47, 83, 5][level - 1];
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({required this.palette, required this.boat});

  static const int _dashes = 74;
  static const int _ripples = 46;

  final Palette palette;
  final double boat;

  void _paintRipples(Canvas canvas, Size size, Color color) {
    final random = Random(3);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: 0.2);
    for (var index = 0; index < _ripples; index += 1) {
      final place = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      canvas.drawPath(
        Path()
          ..moveTo(place.dx, place.dy)
          ..relativeQuadraticBezierTo(5, -6, 10, 0)
          ..relativeQuadraticBezierTo(5, 6, 10, 0)
          ..relativeQuadraticBezierTo(5, -6, 10, 0),
        paint,
      );
    }
  }

  void _paintRoute(Canvas canvas, Size size, Color color) {
    final paint = Paint()
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < _dashes; index += 1) {
      final start = index / _dashes;
      paint.color = start < boat ? color : color.withValues(alpha: 0.36);
      canvas.drawLine(
        VoyageMap.routePoint(start, size),
        VoyageMap.routePoint((index + 0.5) / _dashes, size),
        paint,
      );
    }
  }

  void _paintCompass(Canvas canvas, Size size, Color color) {
    final center = Offset(size.width - 58, size.height - 56);
    canvas
      ..drawCircle(
        center,
        33,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color.withValues(alpha: 0.5),
      )
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(pi / 4)
      ..drawPath(
        SeaShapes.star(Offset.zero, 24),
        Paint()..color = color.withValues(alpha: 0.38),
      )
      ..restore();
    CutPaper.draw(
      canvas,
      SeaShapes.star(center, 38),
      fill: Paint()..color = palette.highlight,
      shade: palette.shade,
      shadeStrength: 0.3,
      depth: 3,
      fall: const Offset(0, 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final colors = ChartColors.of(palette);
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.light, colors.deep],
        ).createShader(area),
    );
    _paintRipples(canvas, size, colors.line);
    for (final (index, radius) in const [96.0, 80.0].indexed) {
      for (final level in StudyController.levels) {
        final center = VoyageMap.routePoint(VoyageMap.positionOf(level), size);
        canvas.drawPath(
          IslandShape.blob(center, radius, IslandShape.seedOf(level)),
          Paint()
            ..color = Color.lerp(
              colors.light,
              Colors.white,
              0.18,
            )!.withValues(alpha: index == 0 ? 0.32 : 0.5),
        );
      }
    }
    _paintRoute(canvas, size, colors.line);
    _paintCompass(canvas, size, colors.line);
    PaperGrain.cover(canvas, Path()..addRect(area));
    final place = VoyageMap.routePoint(boat, size);
    const height = VoyageMap.boatWidth * PaperBoat.proportion;
    BoatDrawing.draw(
      canvas,
      Rect.fromCenter(
        center: place - const Offset(0, height * 0.3),
        width: VoyageMap.boatWidth,
        height: height,
      ),
      BoatColors.of(palette),
    );
  }

  @override
  bool shouldRepaint(_ChartPainter previous) {
    return previous.palette != palette || previous.boat != boat;
  }
}

class _IslandPainter extends CustomPainter {
  const _IslandPainter({
    required this.level,
    required this.paper,
    required this.shade,
    required this.haze,
    required this.ahead,
    required this.complete,
    required this.flag,
  });

  final int level;
  final FolderColors paper;
  final Color shade;
  final Color haze;
  final bool ahead;
  final bool complete;
  final Color flag;

  Color _fade(Color color) {
    return ahead ? Color.lerp(color, haze, 0.46)! : color;
  }

  void _paintFlag(Canvas canvas, Offset foot) {
    canvas.drawLine(
      foot,
      foot - const Offset(0, 40),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF6B4A2E),
    );
    final top = foot - const Offset(-1.5, 40);
    CutPaper.draw(
      canvas,
      Path()
        ..moveTo(top.dx, top.dy)
        ..lineTo(top.dx + 25, top.dy + 8)
        ..lineTo(top.dx, top.dy + 17)
        ..close(),
      fill: Paint()..color = flag,
      shade: shade,
      shadeStrength: 0.24,
      depth: 2,
      fall: const Offset(0, 1),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final seed = IslandShape.seedOf(level);
    final layers = [
      (radius: 58.0, color: const Color(0xFFFFE9B8), rise: 0.0),
      (
        radius: 49.0,
        color: Color.lerp(paper.pocket, Colors.white, 0.34)!,
        rise: 3.0,
      ),
      (radius: 39.0, color: paper.pocket, rise: 7.0),
      (
        radius: 29.0,
        color: Color.lerp(paper.pocket, paper.folder, 0.34)!,
        rise: 11.0,
      ),
    ];
    for (final layer in layers) {
      CutPaper.draw(
        canvas,
        IslandShape.blob(center - Offset(0, layer.rise), layer.radius, seed),
        fill: Paint()..color = _fade(layer.color),
        shade: shade,
        shadeStrength: 0.26,
        depth: 4,
        fall: const Offset(0, 3),
        rim: Colors.white.withValues(alpha: 0.2),
      );
    }
    final sign = TextPainter(
      text: TextSpan(
        text: VoyageMap.signs[level - 1],
        style: TextStyle(
          fontFamily: AppFonts.chinese,
          fontFamilyFallback: AppFonts.fallback,
          fontSize: 38,
          height: 1,
          color: _fade(paper.onPocket),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sign
      ..paint(canvas, center - Offset(sign.width / 2, sign.height / 2 + 11))
      ..dispose();
    if (complete) {
      _paintFlag(canvas, center + const Offset(26, -14));
    }
  }

  @override
  bool shouldRepaint(_IslandPainter previous) {
    return previous.paper != paper ||
        previous.ahead != ahead ||
        previous.complete != complete;
  }
}
