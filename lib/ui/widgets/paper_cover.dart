import 'package:material_ui/material_ui.dart';

import '../scene/paper_cut.dart';
import '../scene/sea_shapes.dart';
import '../theme/app_theme_data.dart';
import '../theme/folder_colors.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';

class PaperCover extends StatelessWidget {
  const PaperCover({
    super.key,
    required this.paper,
    required this.sign,
    required this.child,
    this.radius = 34,
    this.signSize = 300,
    this.signPlace = const Alignment(1.25, 1.1),
    this.waveHeight = 86,
    this.depth = PaperDepth.card,
    this.edge,
  });

  static const double _edgeGap = 3;

  final FolderColors paper;
  final String sign;
  final Widget child;
  final double radius;
  final double signSize;
  final Alignment signPlace;
  final double waveHeight;
  final PaperDepth depth;
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final edge = this.edge;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: edge ?? paper.pocket,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: PaperShadow.of(palette, depth),
      ),
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _CoverPainter(
                  paper: paper,
                  shade: palette.shade,
                  waveHeight: waveHeight,
                  bottomGap: edge == null ? 0 : _edgeGap,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: ExcludeSemantics(
              child: OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: double.infinity,
                maxHeight: double.infinity,
                alignment: signPlace,
                child: Text(
                  sign,
                  style: TextStyle(
                    fontFamily: AppFonts.chinese,
                    fontFamilyFallback: AppFonts.fallback,
                    fontSize: signSize,
                    height: 1,
                    color: paper.onPocket.withValues(alpha: 0.1),
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter({
    required this.paper,
    required this.shade,
    required this.waveHeight,
    required this.bottomGap,
  });

  static const List<List<Swell>> _swells = [
    [Swell(210, 26), Swell(150, 17), Swell(240, 32)],
    [Swell(270, 24), Swell(200, 16), Swell(300, 30)],
  ];

  final FolderColors paper;
  final Color shade;
  final double waveHeight;
  final double bottomGap;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Rect.fromLTWH(0, 0, size.width, size.height - bottomGap);
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(paper.pocket, Colors.white, 0.22)!, paper.pocket],
        ).createShader(area),
    );
    if (waveHeight > 0) {
      for (var index = 0; index < _swells.length; index += 1) {
        final level = size.height - waveHeight * (index == 0 ? 0.62 : 0.24);
        final shape = SeaShapes.wave(
          width: size.width + 120,
          level: level,
          bottom: size.height + 12,
          swells: _swells[index],
        ).shift(Offset(index == 0 ? -34 : -96, 0));
        CutPaper.draw(
          canvas,
          shape,
          fill: Paint()
            ..color = Color.lerp(
              paper.pocket,
              paper.folder,
              index == 0 ? 0.45 : 0.9,
            )!,
          shade: shade,
          shadeStrength: 0.2,
          depth: 7,
          rim: Colors.white.withValues(alpha: 0.3),
          grain: false,
        );
      }
    }
    canvas.drawRect(area, PaperGrain.paint);
  }

  @override
  bool shouldRepaint(_CoverPainter previous) {
    return previous.paper != paper ||
        previous.waveHeight != waveHeight ||
        previous.bottomGap != bottomGap;
  }
}

class WavyCover extends StatelessWidget {
  const WavyCover({
    super.key,
    required this.paper,
    required this.sign,
    required this.edge,
    required this.signPlace,
    required this.signSize,
    required this.child,
    this.edgeHeight = 34,
  });

  final FolderColors paper;
  final String sign;
  final Color edge;
  final Alignment signPlace;
  final double signSize;
  final double edgeHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PaperCover(
      paper: paper,
      sign: sign,
      radius: 0,
      signSize: signSize,
      signPlace: signPlace,
      waveHeight: 0,
      depth: PaperDepth.flat,
      edge: edge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          child,
          _WaveEdge(color: edge, height: edgeHeight),
        ],
      ),
    );
  }
}

class _WaveEdge extends StatelessWidget {
  const _WaveEdge({required this.color, required this.height});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _EdgePainter(color, Palette.of(context).shade),
      ),
    );
  }
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.color, this.shade);

  final Color color;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, -40, size.width, size.height + 40));
    CutPaper.draw(
      canvas,
      SeaShapes.wave(
        width: size.width + 100,
        level: size.height * 0.94,
        bottom: size.height + 20,
        swells: const [Swell(220, 22), Swell(164, 14), Swell(250, 27)],
      ).shift(const Offset(-60, 0)),
      fill: Paint()..color = color,
      shade: shade,
      shadeStrength: 0.22,
      depth: 6,
      grain: false,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EdgePainter previous) {
    return previous.color != color;
  }
}
