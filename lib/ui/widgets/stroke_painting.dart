import 'dart:ui';

import '../../domain/strokes.dart';

class StrokeScale {
  const StrokeScale(this.size, {this.margin = 0.05});

  static const double _bottom =
      CharacterStrokes.boxSize - CharacterStrokes.topLine;

  final double size;
  final double margin;

  double get factor {
    return size * (1 - 2 * margin) / CharacterStrokes.boxSize;
  }

  Offset toScreen(StrokePoint point) {
    return Offset(
      size * margin + point.x * factor,
      size * (1 - margin) - (point.y + _bottom) * factor,
    );
  }

  StrokePoint fromScreen(Offset offset) {
    return StrokePoint(
      (offset.dx - size * margin) / factor,
      (size * (1 - margin) - offset.dy) / factor - _bottom,
    );
  }
}

class StrokePainting {
  StrokePainting(this.character);

  static const double _brush = 220;

  final CharacterStrokes character;
  final Map<int, Path> _paths = {};
  double? _size;

  void paintStroke(Canvas canvas, StrokeScale scale, int index, Color color) {
    canvas.drawPath(_pathOf(scale, index), Paint()..color = color);
  }

  void paintPart(
    Canvas canvas,
    StrokeScale scale,
    int index,
    Color color,
    double share,
  ) {
    final points = character.medians[index].map(scale.toScreen).toList();
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      line.lineTo(point.dx, point.dy);
    }
    final metric = line.computeMetrics().first;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _brush * scale.factor
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas.save();
    canvas.clipPath(_pathOf(scale, index));
    canvas.drawPath(metric.extractPath(0, metric.length * share), paint);
    canvas.restore();
  }

  Path _pathOf(StrokeScale scale, int index) {
    if (_size != scale.size) {
      _paths.clear();
      _size = scale.size;
    }
    return _paths.putIfAbsent(index, () {
      return _build(scale, index);
    });
  }

  Path _build(StrokeScale scale, int index) {
    final path = Path();
    for (final step in OutlineStep.parse(character.outlines[index])) {
      final points = step.points.map(scale.toScreen).toList();
      switch (step.kind) {
        case OutlineStepKind.move:
          path.moveTo(points[0].dx, points[0].dy);
        case OutlineStepKind.line:
          path.lineTo(points[0].dx, points[0].dy);
        case OutlineStepKind.curve:
          path.cubicTo(
            points[0].dx,
            points[0].dy,
            points[1].dx,
            points[1].dy,
            points[2].dx,
            points[2].dy,
          );
        case OutlineStepKind.close:
          path.close();
      }
    }
    return path;
  }
}
