import 'dart:math';

class StrokePoint {
  const StrokePoint(this.x, this.y);

  final double x;
  final double y;

  double distanceTo(StrokePoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return sqrt(dx * dx + dy * dy);
  }

  StrokePoint minus(StrokePoint other) {
    return StrokePoint(x - other.x, y - other.y);
  }

  @override
  bool operator ==(Object other) {
    return other is StrokePoint && other.x == x && other.y == y;
  }

  @override
  int get hashCode {
    return Object.hash(x, y);
  }
}

enum OutlineStepKind { move, line, curve, close }

class OutlineStep {
  const OutlineStep(this.kind, this.points);

  final OutlineStepKind kind;
  final List<StrokePoint> points;

  static List<OutlineStep> parse(String outline) {
    final parts = outline.trim().split(RegExp(r'\s+'));
    final steps = <OutlineStep>[];
    var current = const StrokePoint(0, 0);
    var index = 0;

    StrokePoint next() {
      final point = StrokePoint(
        double.parse(parts[index]),
        double.parse(parts[index + 1]),
      );
      index += 2;
      return point;
    }

    while (index < parts.length) {
      final command = parts[index];
      index += 1;
      switch (command) {
        case 'M':
          current = next();
          steps.add(OutlineStep(OutlineStepKind.move, [current]));
        case 'L':
          current = next();
          steps.add(OutlineStep(OutlineStepKind.line, [current]));
        case 'Q':
          final control = next();
          final end = next();
          steps.add(
            OutlineStep(OutlineStepKind.curve, [
              _towards(current, control),
              _towards(end, control),
              end,
            ]),
          );
          current = end;
        case 'C':
          final points = [next(), next(), next()];
          steps.add(OutlineStep(OutlineStepKind.curve, points));
          current = points.last;
        case 'Z':
          steps.add(const OutlineStep(OutlineStepKind.close, []));
        default:
          throw FormatException('Неизвестная команда черты: $command');
      }
    }
    return steps;
  }

  static StrokePoint _towards(StrokePoint point, StrokePoint control) {
    return StrokePoint(
      point.x + (control.x - point.x) * 2 / 3,
      point.y + (control.y - point.y) * 2 / 3,
    );
  }
}

class CharacterStrokes {
  const CharacterStrokes({
    required this.character,
    required this.outlines,
    required this.medians,
  });

  factory CharacterStrokes.parse({
    required String character,
    required String outlines,
    required String medians,
  }) {
    return CharacterStrokes(
      character: character,
      outlines: outlines.split(';'),
      medians: parseMedians(medians),
    );
  }

  static const double boxSize = 1024;
  static const double topLine = 900;

  final String character;
  final List<String> outlines;
  final List<List<StrokePoint>> medians;

  int get length {
    return outlines.length;
  }

  static List<List<StrokePoint>> parseMedians(String text) {
    return [
      for (final median in text.split(';'))
        [for (final point in median.split(' ')) _parsePoint(point)],
    ];
  }

  static StrokePoint _parsePoint(String text) {
    final comma = text.indexOf(',');
    return StrokePoint(
      double.parse(text.substring(0, comma)),
      double.parse(text.substring(comma + 1)),
    );
  }
}
