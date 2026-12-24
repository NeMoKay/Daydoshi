import 'dart:math';

import 'package:material_ui/material_ui.dart';

abstract class CollectionEmblem {
  const CollectionEmblem();

  void draw(Canvas canvas, Rect frame);
}

class HeadbandEmblem extends CollectionEmblem {
  const HeadbandEmblem({this.hasLooseEnd = false});

  final bool hasLooseEnd;

  static const Color _cloth = Color(0xFF22305F);
  static const Color _fold = Color(0xFF17214A);
  static const Color _light = Color(0xFF34457F);
  static const Color _metal = Color(0xFFD9DEE6);
  static const Color _metalShade = Color(0xFFA5AEBC);
  static const Color _engraving = Color(0xFF2A3040);

  @override
  void draw(Canvas canvas, Rect frame) {
    final sag = frame.height * 0.14;
    final cloth = Path()
      ..moveTo(frame.left, frame.top)
      ..quadraticBezierTo(
        frame.center.dx,
        frame.top + sag,
        frame.right,
        frame.top,
      )
      ..lineTo(frame.right, frame.bottom - sag)
      ..quadraticBezierTo(
        frame.center.dx,
        frame.bottom + sag,
        frame.left,
        frame.bottom - sag,
      );
    if (hasLooseEnd) {
      cloth.lineTo(
        frame.left + frame.height * 0.4,
        frame.center.dy - sag * 0.3,
      );
    }
    cloth.close();
    canvas.drawPath(cloth, Paint()..color = _cloth);
    canvas.save();
    canvas.clipPath(cloth);
    _drawFolds(canvas, frame);
    canvas.restore();
    _drawPlate(canvas, frame, sag);
  }

  void _drawFolds(Canvas canvas, Rect frame) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = frame.height * 0.05;
    for (final side in const [-1, 1]) {
      final edge = side < 0 ? frame.left : frame.right;
      for (final (height, length, color) in const [
        (0.28, 0.20, _fold),
        (0.52, 0.26, _light),
        (0.74, 0.17, _fold),
      ]) {
        final y = frame.top + frame.height * height;
        final x = edge - side * frame.width * length;
        canvas.drawPath(
          Path()
            ..moveTo(edge, y - frame.height * 0.04)
            ..quadraticBezierTo((edge + x) / 2, y, x, y + frame.height * 0.06),
          paint..color = color,
        );
      }
    }
  }

  void _drawPlate(Canvas canvas, Rect frame, double sag) {
    final height = frame.height * 0.86;
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: frame.center.translate(0, sag * 0.4),
        width: height * 2.7,
        height: height,
      ),
      Radius.circular(height * 0.16),
    );
    canvas.drawRRect(
      plate.shift(Offset(0, height * 0.06)),
      Paint()..color = _fold,
    );
    canvas.drawRRect(
      plate,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF7F9FC), _metal, _metalShade],
        ).createShader(plate.outerRect),
    );
    final rivet = Paint()..color = const Color(0xFF7C8595);
    for (final side in const [-1, 1]) {
      for (final row in const [-1, 0, 1]) {
        canvas.drawCircle(
          plate.center.translate(side * height * 1.17, row * height * 0.28),
          height * 0.055,
          rivet,
        );
      }
    }
    _drawLeaf(canvas, plate.center, height * 0.37);
  }

  void _drawLeaf(Canvas canvas, Offset center, double size) {
    Offset at(double x, double y) {
      return center.translate(x * size, y * size);
    }

    final leaf = Path();
    const turns = 1.55;
    const steps = 48;
    for (var step = 0; step <= steps; step += 1) {
      final share = step / steps;
      final angle = pi * 0.5 + share * turns * 2 * pi;
      final radius = 0.08 + 0.62 * share;
      final x = cos(angle) * radius - 0.1;
      final y = sin(angle) * radius + 0.08;
      if (step == 0) {
        leaf.moveTo(at(x, y).dx, at(x, y).dy);
      } else {
        leaf.lineTo(at(x, y).dx, at(x, y).dy);
      }
    }
    final tip = at(1.25, -0.62);
    final belly = at(0.98, 0.72);
    final base = at(0.0, 0.84);
    final stem = at(-1.2, 0.8);
    final shoulder = at(-0.72, 0.34);
    leaf
      ..quadraticBezierTo(at(0.5, -0.72).dx, at(0.5, -0.72).dy, tip.dx, tip.dy)
      ..quadraticBezierTo(belly.dx, belly.dy, base.dx, base.dy)
      ..lineTo(stem.dx, stem.dy)
      ..lineTo(shoulder.dx, shoulder.dy);
    canvas.drawPath(
      leaf,
      Paint()
        ..color = _engraving
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.17
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

class StrawHatEmblem extends CollectionEmblem {
  const StrawHatEmblem({this.angle = 0});

  final double angle;

  static const Color _straw = Color(0xFFF2C84F);
  static const Color _shade = Color(0xFFD39E2C);
  static const Color _inside = Color(0xFFB98322);
  static const Color _ribbon = Color(0xFFC4161C);
  static const Color _ribbonShade = Color(0xFF8E0D13);

  @override
  void draw(Canvas canvas, Rect frame) {
    canvas.save();
    canvas.translate(frame.center.dx, frame.center.dy);
    canvas.rotate(angle);
    canvas.translate(-frame.width / 2, -frame.height / 2);
    _drawHat(canvas, frame.size);
    canvas.restore();
  }

  void _drawHat(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final brim = Rect.fromLTRB(0, height * 0.52, width, height);
    canvas.drawOval(brim.translate(0, height * 0.05), Paint()..color = _inside);
    canvas.drawOval(brim, Paint()..color = _straw);
    _drawWeave(canvas, brim);

    final left = width * 0.24;
    final right = width * 0.76;
    final base = height * 0.72;
    final crown = Path()
      ..moveTo(left, base)
      ..cubicTo(
        left + width * 0.01,
        height * 0.1,
        width * 0.36,
        0,
        width * 0.5,
        0,
      )
      ..cubicTo(
        width * 0.64,
        0,
        right - width * 0.01,
        height * 0.1,
        right,
        base,
      )
      ..quadraticBezierTo(width * 0.5, height * 0.92, left, base)
      ..close();
    canvas.drawPath(crown, Paint()..color = _straw);
    canvas.save();
    canvas.clipPath(crown);
    final line = Paint()
      ..color = _shade
      ..style = PaintingStyle.stroke
      ..strokeWidth = height * 0.022;
    for (final share in const [0.12, 0.25, 0.38]) {
      canvas.drawPath(
        Path()
          ..moveTo(left, height * share)
          ..quadraticBezierTo(
            width * 0.5,
            height * (share + 0.13),
            right,
            height * share,
          ),
        line,
      );
    }
    final ribbon = Path()
      ..moveTo(0, height * 0.46)
      ..quadraticBezierTo(width * 0.5, height * 0.7, width, height * 0.46)
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(ribbon, Paint()..color = _ribbon);
    canvas.drawPath(
      Path()
        ..moveTo(left, base)
        ..quadraticBezierTo(width * 0.5, height * 0.92, right, base),
      Paint()
        ..color = _ribbonShade
        ..style = PaintingStyle.stroke
        ..strokeWidth = height * 0.05,
    );
    canvas.restore();
  }

  void _drawWeave(Canvas canvas, Rect brim) {
    final paint = Paint()
      ..color = _shade
      ..style = PaintingStyle.stroke
      ..strokeWidth = brim.height * 0.045;
    for (final share in const [0.86, 0.72]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: brim.center,
          width: brim.width * share,
          height: brim.height * share,
        ),
        paint,
      );
    }
  }
}

class SuitEmblem extends CollectionEmblem {
  const SuitEmblem();

  static const Color _shirt = Color(0xFFFFFFFF);
  static const Color _shirtShade = Color(0xFFD5DDE8);
  static const Color _lapel = Color(0xFF2F4C78);
  static const Color _lapelEdge = Color(0xFF16263F);
  static const Color _tie = Color(0xFFE0A126);
  static const Color _tieShade = Color(0xFFB87C12);

  @override
  void draw(Canvas canvas, Rect frame) {
    Offset at(double x, double y) {
      return Offset(frame.left + frame.width * x, frame.top + frame.height * y);
    }

    void fill(List<Offset> points, Color color) {
      canvas.drawPath(Path()..addPolygon(points, true), Paint()..color = color);
    }

    fill([at(0.17, 0), at(0.83, 0), at(0.5, 0.9)], _shirt);
    fill([
      at(0.44, 0.17),
      at(0.56, 0.17),
      at(0.62, 0.62),
      at(0.5, 0.8),
      at(0.38, 0.62),
    ], _tie);
    canvas.save();
    canvas.clipPath(
      Path()..addPolygon([
        at(0.44, 0.17),
        at(0.56, 0.17),
        at(0.62, 0.62),
        at(0.5, 0.8),
        at(0.38, 0.62),
      ], true),
    );
    final stripe = Paint()
      ..color = _tieShade
      ..strokeWidth = frame.height * 0.035;
    for (final y in const [0.3, 0.44, 0.58, 0.72]) {
      canvas.drawLine(at(0.34, y + 0.07), at(0.66, y - 0.07), stripe);
    }
    canvas.restore();
    fill([
      at(0.41, 0.03),
      at(0.59, 0.03),
      at(0.555, 0.18),
      at(0.445, 0.18),
    ], _tieShade);
    fill([
      at(0.17, 0),
      at(0.42, 0),
      at(0.46, 0.06),
      at(0.32, 0.25),
    ], _shirtShade);
    fill([
      at(0.83, 0),
      at(0.58, 0),
      at(0.54, 0.06),
      at(0.68, 0.25),
    ], _shirtShade);
    for (final side in const [-1, 1]) {
      Offset mirrored(double x, double y) {
        return at(0.5 + side * x, y);
      }

      final lapel = [
        mirrored(0.33, 0),
        mirrored(0.46, 0.13),
        mirrored(0.5, 0.36),
        mirrored(0.38, 0.4),
        mirrored(0.46, 0.5),
        mirrored(0.02, 0.98),
        mirrored(0, 0.9),
      ];
      fill(lapel, _lapel);
      canvas.drawPath(
        Path()..addPolygon(lapel, true),
        Paint()
          ..color = _lapelEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = frame.width * 0.014
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }
}

class ChartEmblem extends CollectionEmblem {
  const ChartEmblem();

  static const Color _bar = Color(0xFFA9DEC6);
  static const Color _arrow = Color(0xFF1E9E68);

  @override
  void draw(Canvas canvas, Rect frame) {
    const heights = [0.34, 0.5, 0.44, 0.78];
    final step = frame.width / heights.length;
    for (var index = 0; index < heights.length; index += 1) {
      final height = frame.height * heights[index];
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            frame.left + step * (index + 0.15),
            frame.bottom - height,
            step * 0.7,
            height,
          ),
          topLeft: Radius.circular(step * 0.18),
          topRight: Radius.circular(step * 0.18),
        ),
        Paint()..color = _bar,
      );
    }
    Offset at(double x, double y) {
      return Offset(frame.left + frame.width * x, frame.top + frame.height * y);
    }

    final line = Paint()
      ..color = _arrow
      ..style = PaintingStyle.stroke
      ..strokeWidth = frame.height * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..addPolygon([
          at(0.02, 0.58),
          at(0.36, 0.3),
          at(0.6, 0.42),
          at(1, 0.02),
        ], false)
        ..addPolygon([at(0.8, 0.02), at(1, 0.02), at(1, 0.24)], false),
      line,
    );
  }
}
