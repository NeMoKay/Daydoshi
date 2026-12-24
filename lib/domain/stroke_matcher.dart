import 'dart:math';

import 'strokes.dart';

class StrokeMatcher {
  const StrokeMatcher({this.leniency = 1, this.requiresHooks = true});

  const StrokeMatcher.forgiving() : leniency = 1.7, requiresHooks = false;

  static const double _averageDistance = 350;
  static const double _endDistance = 250;
  static const double _curveDistance = 0.4;
  static const double _minimumLength = 0.35;
  static const double _dotLength = 260;
  static const double _dotDistance = 110;
  static const double _hookShare = 0.35;
  static const double _hookTurn = 0.6;
  static const int _curvePoints = 30;
  static const double _curveStep = 0.05;
  static const List<double> _rotations = [
    pi / 16,
    pi / 32,
    0,
    -pi / 32,
    -pi / 16,
  ];

  final double leniency;
  final bool requiresHooks;

  bool matches({
    required List<StrokePoint> drawn,
    required CharacterStrokes character,
    required int strokeIndex,
    required bool outlineVisible,
  }) {
    final points = _withoutRepeats(drawn);
    final wanted = character.medians[strokeIndex];
    if (!requiresHooks && _marksDot(points, wanted)) {
      return true;
    }
    if (points.length < 2) {
      return false;
    }
    final distanceFactor = outlineVisible || strokeIndex > 0 ? 0.5 : 1.0;
    if (_isChosen(points, wanted, character, strokeIndex, distanceFactor)) {
      return true;
    }
    if (requiresHooks) {
      return false;
    }
    final plain = _withoutHook(wanted);
    return plain.length < wanted.length &&
        _isChosen(points, plain, character, strokeIndex, distanceFactor);
  }

  bool _isChosen(
    List<StrokePoint> points,
    List<StrokePoint> median,
    CharacterStrokes character,
    int strokeIndex,
    double distanceFactor,
  ) {
    final distance = _averageDistanceTo(points, median);
    if (!_fits(points, median, distanceFactor, leniency)) {
      return false;
    }
    var closest = distance;
    for (final later in character.medians.skip(strokeIndex + 1)) {
      if (_fits(points, later, distanceFactor, leniency)) {
        closest = min(closest, _averageDistanceTo(points, later));
      }
    }
    if (closest >= distance) {
      return true;
    }
    final stricter = leniency * 0.6 * (closest + distance) / (2 * distance);
    return _fits(points, median, distanceFactor, stricter);
  }

  bool isReversed({
    required List<StrokePoint> drawn,
    required CharacterStrokes character,
    required int strokeIndex,
    required bool outlineVisible,
  }) {
    return matches(
      drawn: drawn.reversed.toList(),
      character: character,
      strokeIndex: strokeIndex,
      outlineVisible: outlineVisible,
    );
  }

  bool _fits(
    List<StrokePoint> points,
    List<StrokePoint> median,
    double distanceFactor,
    double leniency,
  ) {
    final distance = _averageDistanceTo(points, median);
    if (distance > _averageDistance * distanceFactor * leniency) {
      return false;
    }
    if (points.first.distanceTo(median.first) > _endDistance * leniency) {
      return false;
    }
    if (points.last.distanceTo(median.last) > _endDistance * leniency) {
      return false;
    }
    if (!_sameDirection(points, median)) {
      return false;
    }
    final lengthShare =
        leniency * (_length(points) + 25) / (_length(median) + 25);
    if (lengthShare < _minimumLength) {
      return false;
    }
    return _sameShape(points, median, leniency);
  }

  static bool _marksDot(List<StrokePoint> points, List<StrokePoint> median) {
    if (points.isEmpty || _length(median) > _dotLength) {
      return false;
    }
    if (_length(points) > _length(median) * _minimumLength) {
      return false;
    }
    return _averageDistanceTo(points, median) <= _dotDistance;
  }

  static List<StrokePoint> _withoutHook(List<StrokePoint> median) {
    final limit = _length(median) * _hookShare;
    var tail = 0.0;
    for (var index = median.length - 2; index > 0; index -= 1) {
      tail += median[index].distanceTo(median[index + 1]);
      if (tail > limit) {
        return median;
      }
      final before = median[index].minus(median[index - 1]);
      final after = median.last.minus(median[index]);
      if (_cosine(before, after) < _hookTurn) {
        return median.sublist(0, index + 1);
      }
    }
    return median;
  }

  static List<StrokePoint> _withoutRepeats(List<StrokePoint> points) {
    final result = <StrokePoint>[];
    for (final point in points) {
      if (result.isEmpty || result.last != point) {
        result.add(point);
      }
    }
    return result;
  }

  static double _length(List<StrokePoint> points) {
    var length = 0.0;
    for (var index = 1; index < points.length; index += 1) {
      length += points[index].distanceTo(points[index - 1]);
    }
    return length;
  }

  static double _averageDistanceTo(
    List<StrokePoint> points,
    List<StrokePoint> median,
  ) {
    var total = 0.0;
    for (final point in points) {
      total += median.map(point.distanceTo).reduce(min);
    }
    return total / points.length;
  }

  static List<StrokePoint> _edges(List<StrokePoint> points) {
    return [
      for (var index = 1; index < points.length; index += 1)
        points[index].minus(points[index - 1]),
    ];
  }

  static double _cosine(StrokePoint left, StrokePoint right) {
    const origin = StrokePoint(0, 0);
    final lengths = left.distanceTo(origin) * right.distanceTo(origin);
    if (lengths == 0) {
      return 0;
    }
    return (left.x * right.x + left.y * right.y) / lengths;
  }

  static bool _sameDirection(
    List<StrokePoint> points,
    List<StrokePoint> median,
  ) {
    final medianEdges = _edges(median);
    var total = 0.0;
    for (final edge in _edges(points)) {
      total += medianEdges
          .map((other) {
            return _cosine(edge, other);
          })
          .reduce(max);
    }
    return total > 0;
  }

  static bool _sameShape(
    List<StrokePoint> points,
    List<StrokePoint> median,
    double leniency,
  ) {
    final first = _normalized(points);
    final second = _normalized(median);
    var best = double.infinity;
    for (final angle in _rotations) {
      best = min(best, _curveDistanceBetween(first, _rotated(second, angle)));
    }
    return best <= _curveDistance * leniency;
  }

  static List<StrokePoint> _rotated(List<StrokePoint> points, double angle) {
    return [
      for (final point in points)
        StrokePoint(
          cos(angle) * point.x - sin(angle) * point.y,
          sin(angle) * point.x + cos(angle) * point.y,
        ),
    ];
  }

  static List<StrokePoint> _normalized(List<StrokePoint> points) {
    final curve = _resampled(points, _curvePoints);
    final center = StrokePoint(
      curve.fold(0.0, (sum, point) => sum + point.x) / curve.length,
      curve.fold(0.0, (sum, point) => sum + point.y) / curve.length,
    );
    final centered = [for (final point in curve) point.minus(center)];
    final first = centered.first;
    final last = centered.last;
    final scale = sqrt(
      (first.x * first.x +
              first.y * first.y +
              last.x * last.x +
              last.y * last.y) /
          2,
    );
    if (scale == 0) {
      return centered;
    }
    return _subdivided([
      for (final point in centered)
        StrokePoint(point.x / scale, point.y / scale),
    ]);
  }

  static List<StrokePoint> _resampled(List<StrokePoint> points, int count) {
    final step = _length(points) / (count - 1);
    final result = [points.first];
    var previous = points.first;
    var remaining = points.skip(1).toList();
    for (var index = 0; index < count - 2; index += 1) {
      var distance = step;
      while (remaining.isNotEmpty) {
        final next = remaining.first;
        final gap = previous.distanceTo(next);
        if (gap < distance) {
          distance -= gap;
          previous = remaining.removeAt(0);
          continue;
        }
        final share = gap == 0 ? 0.0 : distance / gap;
        previous = StrokePoint(
          previous.x + (next.x - previous.x) * share,
          previous.y + (next.y - previous.y) * share,
        );
        break;
      }
      result.add(previous);
    }
    result.add(points.last);
    return result;
  }

  static List<StrokePoint> _subdivided(List<StrokePoint> points) {
    final result = [points.first];
    for (final point in points.skip(1)) {
      final previous = result.last;
      final parts = max(1, (previous.distanceTo(point) / _curveStep).ceil());
      for (var part = 1; part <= parts; part += 1) {
        final share = part / parts;
        result.add(
          StrokePoint(
            previous.x + (point.x - previous.x) * share,
            previous.y + (point.y - previous.y) * share,
          ),
        );
      }
    }
    return result;
  }

  static double _curveDistanceBetween(
    List<StrokePoint> first,
    List<StrokePoint> second,
  ) {
    var previous = <double>[];
    for (var row = 0; row < first.length; row += 1) {
      final current = <double>[];
      for (var column = 0; column < second.length; column += 1) {
        final distance = first[row].distanceTo(second[column]);
        current.add(max(distance, _reached(previous, current, row, column)));
      }
      previous = current;
    }
    return previous.last;
  }

  static double _reached(
    List<double> previous,
    List<double> current,
    int row,
    int column,
  ) {
    if (row == 0 && column == 0) {
      return 0;
    }
    if (row == 0) {
      return current[column - 1];
    }
    if (column == 0) {
      return previous[0];
    }
    return min(
      min(previous[column], previous[column - 1]),
      current[column - 1],
    );
  }
}
