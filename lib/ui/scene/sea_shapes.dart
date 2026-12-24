import 'dart:math';

import 'package:material_ui/material_ui.dart';

class Swell {
  const Swell(this.width, this.height);

  final double width;
  final double height;
}

class SeaShapes {
  const SeaShapes._();

  static double periodOf(List<Swell> swells) {
    return swells.fold(0, (sum, swell) {
      return sum + swell.width;
    });
  }

  static Path wave({
    required double width,
    required double level,
    required double bottom,
    required List<Swell> swells,
  }) {
    final path = Path()..moveTo(0, level);
    var x = 0.0;
    var index = 0;
    while (x < width) {
      final swell = swells[index % swells.length];
      final w = swell.width;
      final h = swell.height;
      path
        ..cubicTo(
          x + w * 0.25,
          level,
          x + w * 0.30,
          level - h,
          x + w * 0.58,
          level - h,
        )
        ..cubicTo(
          x + w * 0.76,
          level - h,
          x + w * 0.90,
          level - h * 0.80,
          x + w * 0.88,
          level - h * 0.46,
        )
        ..cubicTo(
          x + w * 0.85,
          level - h * 0.66,
          x + w * 0.75,
          level - h * 0.70,
          x + w * 0.71,
          level - h * 0.52,
        )
        ..cubicTo(
          x + w * 0.66,
          level - h * 0.28,
          x + w * 0.80,
          level,
          x + w,
          level,
        );
      x += w;
      index += 1;
    }
    return path
      ..lineTo(x, bottom)
      ..lineTo(0, bottom)
      ..close();
  }

  static Path waveCuts({
    required double width,
    required double level,
    required List<Swell> swells,
  }) {
    final path = Path();
    var x = 0.0;
    var index = 0;
    while (x < width) {
      final swell = swells[index % swells.length];
      final w = swell.width;
      final h = swell.height;
      for (final inset in const [0.26, 0.52]) {
        final top = level - h * (1 - inset);
        final shift = w * inset * 0.22;
        path
          ..moveTo(x + w * 0.21 + shift, level - h * 0.02)
          ..cubicTo(
            x + w * 0.34 + shift * 0.6,
            level - h * 0.10,
            x + w * 0.37 + shift * 0.5,
            top,
            x + w * (0.60 - inset * 0.06),
            top,
          );
      }
      x += w;
      index += 1;
    }
    return path;
  }

  static Path peak({
    required double center,
    required double base,
    required double width,
    required double height,
    double lean = 0,
  }) {
    final half = width / 2;
    final top = center + lean * half;
    return Path()
      ..moveTo(center - half, base)
      ..cubicTo(
        center - half * 0.62,
        base - height * 0.16,
        top - half * 0.66,
        base - height,
        top,
        base - height,
      )
      ..cubicTo(
        top + half * 0.52,
        base - height,
        center + half * 0.56,
        base - height * 0.22,
        center + half,
        base,
      )
      ..close();
  }

  static Path cloud(double unit) {
    RRect pill(double left, double top, double right, double bottom) {
      return RRect.fromLTRBR(
        left * unit,
        top * unit,
        right * unit,
        bottom * unit,
        Radius.circular((bottom - top) * unit / 2),
      );
    }

    var shape = Path()..addRRect(pill(0, 1.9, 7.4, 3));
    for (final part in [
      pill(1.1, 0.95, 5.1, 2.15),
      pill(2.0, 0, 4.0, 1.5),
      pill(4.6, 1.3, 6.6, 2.4),
    ]) {
      shape = Path.combine(PathOperation.union, shape, Path()..addRRect(part));
    }
    return shape;
  }

  static Path cloudCuts(double unit) {
    final path = Path();
    for (final curl in const [
      Offset(3.0, 0.78),
      Offset(5.6, 1.86),
      Offset(1.9, 1.56),
    ]) {
      const turns = 26;
      for (var step = 0; step <= turns; step += 1) {
        final angle = step / turns * 3.4 * pi;
        final radius = unit * 0.44 * (1 - step / turns * 0.82);
        final point =
            curl * unit + Offset(cos(angle) * radius, sin(angle) * radius);
        if (step == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
    }
    return path;
  }

  static Path star(Offset center, double radius) {
    final inner = radius * 0.26;
    final path = Path();
    for (var index = 0; index < 8; index += 1) {
      final reach = index.isEven ? radius : inner;
      final angle = index * pi / 4 - pi / 2;
      final point = center + Offset(cos(angle), sin(angle)) * reach;
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  static Path lantern(Rect area) {
    final bulge = area.height * 0.16;
    return Path()
      ..moveTo(area.left + bulge, area.top)
      ..lineTo(area.right - bulge, area.top)
      ..cubicTo(
        area.right + bulge * 0.35,
        area.top + area.height * 0.22,
        area.right + bulge * 0.35,
        area.bottom - area.height * 0.22,
        area.right - bulge,
        area.bottom,
      )
      ..lineTo(area.left + bulge, area.bottom)
      ..cubicTo(
        area.left - bulge * 0.35,
        area.bottom - area.height * 0.22,
        area.left - bulge * 0.35,
        area.top + area.height * 0.22,
        area.left + bulge,
        area.top,
      )
      ..close();
  }
}
