import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class PaperConfetti extends StatefulWidget {
  const PaperConfetti({super.key});

  @override
  State<PaperConfetti> createState() {
    return _PaperConfettiState();
  }
}

class _PaperConfettiState extends State<PaperConfetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final List<_Scrap> _scraps = _Scrap.scatter(80);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && _motion.value == 0) {
      _motion.forward();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ConfettiPainter(
            motion: _motion,
            scraps: _scraps,
            colors: [
              palette.highlight,
              palette.seal,
              for (final paper in palette.papers) paper.pocket,
            ],
          ),
        ),
      ),
    );
  }
}

class _Scrap {
  const _Scrap({
    required this.x,
    required this.delay,
    required this.size,
    required this.turn,
    required this.sway,
    required this.color,
  });

  final double x;
  final double delay;
  final double size;
  final double turn;
  final double sway;
  final int color;

  static List<_Scrap> scatter(int count) {
    final random = Random(3);
    return [
      for (var index = 0; index < count; index += 1)
        _Scrap(
          x: random.nextDouble(),
          delay: random.nextDouble() * 0.38,
          size: 7 + random.nextDouble() * 8,
          turn: (random.nextDouble() - 0.5) * 18,
          sway: random.nextDouble() * 2 * pi,
          color: random.nextInt(64),
        ),
    ];
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.motion,
    required this.scraps,
    required this.colors,
  }) : super(repaint: motion);

  final Animation<double> motion;
  final List<_Scrap> scraps;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (motion.value == 0 || motion.value == 1) {
      return;
    }
    for (final scrap in scraps) {
      final way = ((motion.value - scrap.delay) / (1 - scrap.delay)).clamp(
        0.0,
        1.0,
      );
      if (way == 0 || way == 1) {
        continue;
      }
      final fall = way * (0.55 + way * 0.45);
      canvas
        ..save()
        ..translate(
          size.width * scrap.x + sin(way * 7 + scrap.sway) * 26,
          -20 + (size.height + 40) * fall,
        )
        ..rotate(scrap.turn * way)
        ..scale(1, 0.35 + cos(way * 16 + scrap.sway).abs() * 0.65);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: scrap.size,
            height: scrap.size * 1.35,
          ),
          const Radius.circular(2),
        ),
        Paint()
          ..color = colors[scrap.color % colors.length].withValues(
            alpha: way > 0.85 ? (1 - way) / 0.15 : 1,
          ),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter previous) {
    return previous.motion != motion;
  }
}
