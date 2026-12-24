import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class SealStamp extends StatelessWidget {
  const SealStamp({
    super.key,
    required this.text,
    this.size = 84,
    this.color,
    this.onColor,
    this.angle = 0,
  });

  final String text;
  final double size;
  final Color? color;
  final Color? onColor;
  final double angle;

  List<List<String>> get _columns {
    final signs = text.characters.toList();
    if (signs.length < 3) {
      return [signs];
    }
    final half = (signs.length / 2).ceil();
    return [signs.sublist(half), signs.sublist(0, half)];
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final columns = _columns;
    final rows = columns.last.length;
    final signSize = size * (rows == 1 ? 0.66 : 0.41);
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: angle,
        child: CustomPaint(
          painter: _SealPainter(
            color: color ?? palette.seal,
            line: onColor ?? palette.onSeal,
            seed: text.hashCode,
          ),
          child: SizedBox.square(
            dimension: size,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final column in columns)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final sign in column)
                        Text(
                          sign,
                          style: TextStyle(
                            fontFamily: AppFonts.chinese,
                            fontFamilyFallback: AppFonts.fallback,
                            fontSize: signSize,
                            height: 1.02,
                            leadingDistribution: TextLeadingDistribution.even,
                            fontWeight: FontWeight.w700,
                            color: onColor ?? palette.onSeal,
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SealPainter extends CustomPainter {
  const _SealPainter({
    required this.color,
    required this.line,
    required this.seed,
  });

  final Color color;
  final Color line;
  final int seed;

  Path _shape(Size size, Random random) {
    final side = size.shortestSide;
    final corner = side * 0.14;
    final wobble = side * 0.012;
    double shake() {
      return (random.nextDouble() - 0.5) * 2 * wobble;
    }

    final path = Path()..moveTo(corner, shake());
    const steps = 7;
    void edge(Offset from, Offset to) {
      for (var step = 1; step <= steps; step += 1) {
        final point = Offset.lerp(from, to, step / steps)!;
        final across = (to - from).dx.abs() > (to - from).dy.abs();
        path.lineTo(
          point.dx + (across ? 0 : shake()),
          point.dy + (across ? shake() : 0),
        );
      }
    }

    edge(Offset(corner, 0), Offset(side - corner, 0));
    path.quadraticBezierTo(side, 0, side, corner);
    edge(Offset(side, corner), Offset(side, side - corner));
    path.quadraticBezierTo(side, side, side - corner, side);
    edge(Offset(side - corner, side), Offset(corner, side));
    path.quadraticBezierTo(0, side, 0, side - corner);
    edge(Offset(0, side - corner), Offset(0, corner));
    return path
      ..quadraticBezierTo(0, 0, corner, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(seed);
    final specks = Path();
    for (var index = 0; index < 26; index += 1) {
      specks.addOval(
        Rect.fromCircle(
          center: Offset(
            random.nextDouble() * size.width,
            random.nextDouble() * size.height,
          ),
          radius: size.width * (0.004 + random.nextDouble() * 0.012),
        ),
      );
    }
    final shape = Path.combine(
      PathOperation.difference,
      _shape(size, random),
      specks,
    );
    canvas
      ..drawPath(shape, Paint()..color = color)
      ..drawRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(size.width * 0.07),
          Radius.circular(size.width * 0.09),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size.width * 0.022
          ..color = line.withValues(alpha: 0.9),
      );
  }

  @override
  bool shouldRepaint(_SealPainter previous) {
    return previous.color != color ||
        previous.line != line ||
        previous.seed != seed;
  }
}

class PressedSeal extends StatefulWidget {
  const PressedSeal({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 260),
  });

  final Widget child;
  final Duration delay;

  @override
  State<PressedSeal> createState() {
    return _PressedSealState();
  }
}

class _PressedSealState extends State<PressedSeal>
    with SingleTickerProviderStateMixin {
  static const Duration _press = Duration(milliseconds: 280);

  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: widget.delay + _press,
  );
  late final Animation<double> _place = CurvedAnimation(
    parent: _motion,
    curve: Interval(
      widget.delay.inMilliseconds / _motion.duration!.inMilliseconds,
      1,
      curve: AppMotion.arrive,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
    } else if (_motion.value == 0) {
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
    return FadeTransition(
      opacity: _place,
      child: ScaleTransition(
        scale: Tween<double>(begin: 1.7, end: 1).animate(_place),
        child: widget.child,
      ),
    );
  }
}
