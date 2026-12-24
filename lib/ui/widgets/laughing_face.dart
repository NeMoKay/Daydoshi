import 'dart:math';

import 'package:material_ui/material_ui.dart';

class LaughingFace extends StatelessWidget {
  const LaughingFace({
    super.key,
    required this.mouth,
    this.squint = 0,
    this.height = 460,
  });

  static const Size canvas = Size(360, 440);

  final double mouth;
  final double squint;
  final double height;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(height * canvas.aspectRatio, height),
      painter: _FacePainter(mouth: mouth, squint: squint),
    );
  }
}

class _FacePainter extends CustomPainter {
  const _FacePainter({required this.mouth, required this.squint});

  static const Color _skin = Color(0xFFFBD3BE);
  static const Color _skinLight = Color(0xFFFFE4D4);
  static const Color _skinShade = Color(0xFFEDB29B);
  static const Color _blush = Color(0xFFF58E86);
  static const Color _hair = Color(0xFFA9845F);
  static const Color _hairDark = Color(0xFF80603F);
  static const Color _hairLight = Color(0xFFD9B98F);
  static const Color _line = Color(0xFF5B3A2E);
  static const Color _iris = Color(0xFF5B9BD8);
  static const Color _lips = Color(0xFFD9686B);
  static const Color _inside = Color(0xFF6E1F2B);
  static const Color _tongue = Color(0xFFF08A8C);
  static const Color _top = Color(0xFF27304A);
  static const Color _topShade = Color(0xFF1B2236);
  static const Offset _bun = Offset(184, 62);

  final double mouth;
  final double squint;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / LaughingFace.canvas.width);
    _paintLooseHair(canvas);
    _paintBun(canvas);
    _paintBody(canvas);
    _paintHead(canvas);
    _paintHairline(canvas);
    _paintCheeks(canvas);
    _paintEye(canvas, const Offset(130, 232), 1);
    _paintEye(canvas, const Offset(230, 232), -1);
    _paintNose(canvas);
    _paintMouth(canvas);
    canvas.restore();
  }

  Paint _fill(Color color) {
    return Paint()..color = color;
  }

  Paint _stroke(Color color, double width) {
    return Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width
      ..color = color;
  }

  void _paintLooseHair(Canvas canvas) {
    final random = Random(11);
    for (var index = 0; index < 46; index += 1) {
      final angle = pi * (1.02 + 0.96 * index / 45);
      final root = Offset(180 + 116 * cos(angle), 214 + 128 * sin(angle));
      final length = 12 + random.nextDouble() * 20;
      final bend = (random.nextDouble() - 0.5) * 0.9;
      final tip = root + Offset.fromDirection(angle + bend, length);
      final middle = root + Offset.fromDirection(angle, length * 0.6);
      final path = Path()
        ..moveTo(root.dx, root.dy)
        ..quadraticBezierTo(middle.dx, middle.dy, tip.dx, tip.dy);
      canvas.drawPath(path, _stroke(index.isEven ? _hairLight : _hair, 1.8));
    }
    for (var index = 0; index < 26; index += 1) {
      final angle = pi * (0.95 + 1.1 * index / 25);
      final root = _bun + Offset(44 * cos(angle), 36 * sin(angle));
      final length = 8 + random.nextDouble() * 15;
      final bend = (random.nextDouble() - 0.5) * 1.3;
      final tip = root + Offset.fromDirection(angle + bend, length);
      canvas.drawLine(root, tip, _stroke(_hairLight, 1.7));
    }
  }

  void _paintBun(Canvas canvas) {
    final shape = Path()
      ..addOval(Rect.fromCenter(center: _bun, width: 104, height: 82));
    canvas.drawPath(shape, _fill(_hair));
    canvas.save();
    canvas.clipPath(shape);
    for (var index = 0; index < 7; index += 1) {
      final spread = 14.0 + index * 13;
      final rect = Rect.fromCenter(
        center: _bun + Offset(index.isEven ? -8 : 9, 6),
        width: spread * 1.5,
        height: spread,
      );
      canvas.drawArc(
        rect,
        index * 0.9,
        pi * 1.15,
        false,
        _stroke(index.isEven ? _hairDark : _hairLight, 3),
      );
    }
    canvas.restore();
  }

  void _paintBody(Canvas canvas) {
    final shoulders = Path()
      ..moveTo(30, 640)
      ..lineTo(36, 440)
      ..cubicTo(44, 388, 96, 372, 132, 362)
      ..lineTo(228, 362)
      ..cubicTo(264, 372, 316, 388, 324, 440)
      ..lineTo(330, 640)
      ..close();
    canvas.drawPath(shoulders, _fill(_top));
    final neck = Path()
      ..moveTo(138, 326)
      ..lineTo(134, 372)
      ..quadraticBezierTo(180, 412, 226, 372)
      ..lineTo(222, 326)
      ..close();
    canvas.drawPath(neck, _fill(_skinShade));
    final collar = Path()
      ..moveTo(130, 366)
      ..quadraticBezierTo(180, 420, 230, 366);
    canvas.drawPath(collar, _stroke(_topShade, 8));
  }

  void _paintHead(Canvas canvas) {
    for (final side in [-1.0, 1.0]) {
      final ear = Rect.fromCenter(
        center: Offset(180 + side * 120, 240),
        width: 30,
        height: 48,
      );
      canvas.drawOval(ear, _fill(_skin));
      canvas.drawOval(ear.deflate(8), _fill(_skinShade));
    }
    final face = _face();
    final light = const RadialGradient(
      center: Alignment(-0.15, -0.35),
      radius: 0.95,
      colors: [_skinLight, _skin, _skinShade],
      stops: [0, 0.62, 1],
    ).createShader(face.getBounds());
    canvas.drawPath(face, Paint()..shader = light);
  }

  Path _face() {
    return Path()
      ..moveTo(180, 92)
      ..cubicTo(256, 92, 298, 146, 300, 222)
      ..cubicTo(302, 304, 248, 366, 180, 366)
      ..cubicTo(112, 366, 58, 304, 60, 222)
      ..cubicTo(62, 146, 104, 92, 180, 92)
      ..close();
  }

  void _paintHairline(Canvas canvas) {
    final cap = Path()
      ..moveTo(57, 236)
      ..cubicTo(48, 128, 104, 78, 180, 78)
      ..cubicTo(256, 78, 312, 128, 303, 236)
      ..cubicTo(296, 190, 272, 148, 226, 134)
      ..cubicTo(196, 126, 164, 126, 134, 134)
      ..cubicTo(88, 148, 64, 190, 57, 236)
      ..close();
    canvas.drawPath(cap, _fill(_hair));
    canvas.save();
    canvas.clipPath(cap);
    for (var index = 0; index <= 16; index += 1) {
      final part = index / 16;
      final angle = pi * (1.0 + part);
      final start = Offset(180 + 124 * cos(angle), 226 + 106 * sin(angle));
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(
          180 + 104 * cos(angle),
          126 + 30 * sin(angle),
          184,
          78,
        );
      final color = index % 3 == 0 ? _hairLight : _hairDark;
      canvas.drawPath(
        path,
        _stroke(color.withValues(alpha: 0.6), index.isEven ? 2.4 : 1.6),
      );
    }
    canvas.restore();
  }

  void _paintCheeks(Canvas canvas) {
    for (final center in const [Offset(104, 276), Offset(256, 276)]) {
      final area = Rect.fromCenter(center: center, width: 84, height: 62);
      final glow = RadialGradient(
        colors: [_blush.withValues(alpha: 0.7), _blush.withValues(alpha: 0)],
      ).createShader(area);
      canvas.drawOval(area, Paint()..shader = glow);
    }
  }

  void _paintEye(Canvas canvas, Offset center, double side) {
    const arch = 24.0;
    final lower = arch * (0.1 + squint * 0.82);
    final left = center + const Offset(-27, 4);
    final right = center + const Offset(27, 4);
    final eye = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(center.dx, center.dy - arch, right.dx, right.dy)
      ..quadraticBezierTo(center.dx, center.dy - lower, left.dx, left.dy)
      ..close();
    canvas.drawPath(eye, _fill(Colors.white));
    canvas.save();
    canvas.clipPath(eye);
    canvas.drawCircle(center + const Offset(0, -4), 12, _fill(_iris));
    canvas.drawCircle(center + const Offset(0, -4), 5.4, _fill(_line));
    canvas.drawCircle(center + const Offset(4, -7), 2.2, _fill(Colors.white));
    canvas.restore();
    final lid = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(center.dx, center.dy - arch, right.dx, right.dy);
    canvas.drawPath(lid, _stroke(_line, 4.6));
    final outer = side > 0 ? left : right;
    canvas.drawLine(outer, outer + Offset(-side * 9, -5), _stroke(_line, 3.4));
    final fold = Path()
      ..moveTo(left.dx + 8, left.dy + 10)
      ..quadraticBezierTo(
        center.dx,
        center.dy + 8,
        right.dx - 8,
        right.dy + 10,
      );
    canvas.drawPath(fold, _stroke(_skinShade, 2.6));
    final lift = squint * 3;
    final brow = Path()
      ..moveTo(center.dx - side * 34, center.dy - 25 - lift)
      ..quadraticBezierTo(
        center.dx - side * 8,
        center.dy - 47 - lift,
        center.dx + side * 26,
        center.dy - 31 - lift,
      );
    canvas.drawPath(brow, _stroke(_hairDark, 6.4));
  }

  void _paintNose(Canvas canvas) {
    final nose = Path()
      ..moveTo(164, 268)
      ..quadraticBezierTo(180, 281, 196, 268);
    canvas.drawPath(nose, _stroke(const Color(0xFFDB937E), 4));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(180, 257), width: 15, height: 10),
      _fill(Colors.white.withValues(alpha: 0.4)),
    );
  }

  void _paintMouth(Canvas canvas) {
    final drop = 10 + 40 * mouth;
    final reach = 56 - 10 * (1 - mouth);
    final left = Offset(180 - reach, 292);
    final right = Offset(180 + reach, 292);
    final shape = Path()
      ..moveTo(left.dx, left.dy)
      ..quadraticBezierTo(180, 304, right.dx, right.dy)
      ..cubicTo(
        right.dx - 6,
        294 + drop * 0.9,
        214,
        300 + drop,
        180,
        300 + drop,
      )
      ..cubicTo(
        146,
        300 + drop,
        left.dx + 6,
        294 + drop * 0.9,
        left.dx,
        left.dy,
      )
      ..close();
    canvas.drawPath(shape, _fill(_inside));
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(180, 306 + drop), width: 70, height: 40),
      _fill(_tongue),
    );
    final teeth = Path()
      ..moveTo(left.dx, left.dy - 4)
      ..lineTo(right.dx, right.dy - 4)
      ..lineTo(right.dx - 4, 303)
      ..quadraticBezierTo(180, 324, left.dx + 4, 303)
      ..close();
    canvas.drawPath(teeth, _fill(Colors.white));
    canvas.clipPath(teeth);
    for (var index = -2; index <= 2; index += 1) {
      final x = 180.0 + index * 16;
      canvas.drawLine(
        Offset(x, 292),
        Offset(x, 316),
        _stroke(const Color(0xFFE3D9D6), 1.4),
      );
    }
    canvas.restore();
    canvas.drawPath(shape, _stroke(_lips, 4.6));
    for (final side in [-1.0, 1.0]) {
      final corner = Offset(180 + side * (reach + 7), 288);
      final dimple = Path()
        ..moveTo(corner.dx - side * 3, corner.dy - 6)
        ..quadraticBezierTo(
          corner.dx + side * 5,
          corner.dy + 1,
          corner.dx,
          corner.dy + 10,
        );
      canvas.drawPath(dimple, _stroke(const Color(0xFFDB937E), 3));
    }
  }

  @override
  bool shouldRepaint(_FacePainter previous) {
    return previous.mouth != mouth || previous.squint != squint;
  }
}
