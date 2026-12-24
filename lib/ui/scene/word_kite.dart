import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'sea_shapes.dart';

class WordKite extends StatefulWidget {
  const WordKite({
    super.key,
    required this.word,
    required this.index,
    required this.glows,
    required this.onPressed,
  });

  static const double _signSize = 37;
  static const double _widestText = 132;
  static const double _sides = 56;

  final Word word;
  final int index;
  final bool glows;
  final VoidCallback onPressed;

  static double widthOf(Word word) {
    final signs = word.hanzi.length * _signSize;
    final sound = word.pinyin.length * 8.0;
    return min(max(signs, sound), _widestText) + _sides;
  }

  @override
  State<WordKite> createState() {
    return _WordKiteState();
  }
}

class _WordKiteState extends State<WordKite> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${widget.word.hanzi}, ${widget.word.gloss}',
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (event) {
          setState(() {
            _hovered = true;
          });
        },
        onExit: (event) {
          setState(() {
            _hovered = false;
          });
        },
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Tooltip(
            message: widget.word.gloss,
            excludeFromSemantics: true,
            child: AnimatedScale(
              scale: _hovered ? 1.08 : 1,
              duration: AppMotion.hover,
              curve: AppMotion.arrive,
              child: widget.glows
                  ? _Lantern(word: widget.word, index: widget.index)
                  : _PaperKite(word: widget.word, index: widget.index),
            ),
          ),
        ),
      ),
    );
  }
}

class _KiteText extends StatelessWidget {
  const _KiteText({required this.word, required this.color});

  final Word word;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: WordKite._widestText),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              word.hanzi,
              style: AppText.hanzi(
                context,
                size: WordKite._signSize,
              ).copyWith(color: color, height: 1.1),
            ),
            Text(
              word.pinyin,
              style: AppText.pinyin(
                context,
                size: 14,
              ).copyWith(color: color.withValues(alpha: 0.9)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaperKite extends StatelessWidget {
  const _PaperKite({required this.word, required this.index});

  final Word word;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = palette.wordCards[index % palette.wordCards.length];
    final ribbon = palette.wordCards[(index + 1) % palette.wordCards.length];
    return CustomPaint(
      painter: _RibbonPainter(ribbon),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 11, 20, 11),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.3)!, color],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: PaperShadow.of(palette, PaperDepth.lifted),
        ),
        child: _KiteText(word: word, color: palette.textOn(color)),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    for (final side in const [-1.0, 1.0]) {
      final x = size.width / 2 + side * 7;
      final path = Path()
        ..moveTo(x - 4, size.height - 4)
        ..cubicTo(
          x - 12 + side * 4,
          size.height + 14,
          x + 10 + side * 4,
          size.height + 20,
          x + side * 8,
          size.height + 36,
        )
        ..lineTo(x + side * 8 + 8, size.height + 32)
        ..cubicTo(
          x + 18 + side * 4,
          size.height + 16,
          x - 2 + side * 4,
          size.height + 12,
          x + 4,
          size.height - 4,
        )
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = side < 0 ? color : Color.lerp(color, Colors.black, 0.1)!,
      );
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter previous) {
    return previous.color != color;
  }
}

class _Lantern extends StatelessWidget {
  const _Lantern({required this.word, required this.index});

  final Word word;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = palette.isDaydoshi
        ? palette.wordCards[index % palette.wordCards.length]
        : const Color(0xFFF0603C);
    return CustomPaint(
      painter: _LanternPainter(color),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 17, 28, 17),
        child: _KiteText(word: word, color: const Color(0xFFFFF6E4)),
      ),
    );
  }
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter(this.color);

  static const Color _gold = Color(0xFFF6BD45);
  static const Color _goldShade = Color(0xFFB9801A);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(0, 8, size.width, size.height - 16);
    canvas.drawOval(
      body.inflate(16),
      Paint()
        ..color = const Color(0xFFFF8A3D).withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
    );
    final shape = SeaShapes.lantern(body);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.35),
          radius: 0.95,
          colors: [
            Color.lerp(color, const Color(0xFFFFB057), 0.55)!,
            color,
            Color.lerp(color, const Color(0xFF3A050B), 0.42)!,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(body),
    );
    canvas
      ..save()
      ..clipPath(shape);
    final rib = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFFFFD9A0).withValues(alpha: 0.26);
    for (final share in const [0.18, 0.5, 0.82]) {
      final x = body.left + body.width * share;
      final bend = (share - 0.5) * body.width * 0.24;
      canvas.drawPath(
        Path()
          ..moveTo(x - bend * 0.5, body.top)
          ..quadraticBezierTo(
            x + bend,
            body.center.dy,
            x - bend * 0.5,
            body.bottom,
          ),
        rib,
      );
    }
    canvas.restore();
    final cap = Size(size.width * 0.52, 9);
    for (final y in [body.top, body.bottom]) {
      final area = Rect.fromCenter(
        center: Offset(size.width / 2, y),
        width: cap.width,
        height: cap.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(area, const Radius.circular(4)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_gold, _goldShade],
          ).createShader(area),
      );
    }
    final thread = Paint()
      ..color = _gold
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final foot = Offset(size.width / 2, body.bottom + 4);
    canvas.drawLine(foot, foot + const Offset(0, 9), thread);
    for (final spread in const [-4.0, -1.5, 1.5, 4.0]) {
      canvas.drawLine(
        foot + const Offset(0, 9),
        foot + Offset(spread, 26),
        thread,
      );
    }
  }

  @override
  bool shouldRepaint(_LanternPainter previous) {
    return previous.color != color;
  }
}
