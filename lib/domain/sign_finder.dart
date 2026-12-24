import 'dart:math';
import 'dart:typed_data';

import 'strokes.dart';

class SignShape {
  const SignShape._(this.sign, this.count, this._points);

  factory SignShape.of(String sign, List<List<StrokePoint>> strokes) {
    final box = _Box.around(strokes);
    final points = Float64List(strokes.length * _numbersPerStroke);
    var place = 0;
    for (final stroke in strokes) {
      for (final point in _evenly(stroke)) {
        points[place] = box.across(point);
        points[place + 1] = box.down(point);
        place += 2;
      }
    }
    return SignShape._(sign, strokes.length, points);
  }

  static const int _pointsPerStroke = 8;
  static const int _numbersPerStroke = _pointsPerStroke * 2;
  static const int _middle = (_pointsPerStroke ~/ 2) * 2;
  static const double _farAway = 0.45;
  static const double _backwards = 0.09;

  final String sign;
  final int count;
  final Float64List _points;

  double distanceTo(SignShape other, int own, int others) {
    final first = own * _numbersPerStroke;
    final second = others * _numbersPerStroke;
    final apart = _gap(other, first + _middle, second + _middle);
    if (apart > _farAway) {
      return apart;
    }
    var straight = 0.0;
    var reversed = 0.0;
    for (var step = 0; step < _numbersPerStroke; step += 2) {
      straight += _gap(other, first + step, second + step);
      reversed += _gap(
        other,
        first + step,
        second + _numbersPerStroke - 2 - step,
      );
    }
    return min(
      straight / _pointsPerStroke,
      reversed / _pointsPerStroke + _backwards,
    );
  }

  double _gap(SignShape other, int own, int others) {
    final across = _points[own] - other._points[others];
    final down = _points[own + 1] - other._points[others + 1];
    return sqrt(across * across + down * down);
  }

  static List<StrokePoint> _evenly(List<StrokePoint> stroke) {
    var length = 0.0;
    for (var index = 1; index < stroke.length; index += 1) {
      length += stroke[index].distanceTo(stroke[index - 1]);
    }
    if (length == 0) {
      return List.filled(_pointsPerStroke, stroke.first);
    }
    final step = length / (_pointsPerStroke - 1);
    final result = [stroke.first];
    var passed = 0.0;
    for (var index = 1; index < stroke.length; index += 1) {
      final from = stroke[index - 1];
      final to = stroke[index];
      final gap = to.distanceTo(from);
      while (result.length < _pointsPerStroke - 1 &&
          passed + gap >= step * result.length) {
        final share = (step * result.length - passed) / gap;
        result.add(
          StrokePoint(
            from.x + (to.x - from.x) * share,
            from.y + (to.y - from.y) * share,
          ),
        );
      }
      passed += gap;
    }
    while (result.length < _pointsPerStroke) {
      result.add(stroke.last);
    }
    return result;
  }
}

class _Box {
  const _Box(this._middle, this._width, this._height);

  factory _Box.around(List<List<StrokePoint>> strokes) {
    var left = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.infinity;
    var top = double.negativeInfinity;
    for (final stroke in strokes) {
      for (final point in stroke) {
        left = min(left, point.x);
        right = max(right, point.x);
        bottom = min(bottom, point.y);
        top = max(top, point.y);
      }
    }
    final smallest = max(max(right - left, top - bottom) * _slimmest, 1.0);
    return _Box(
      StrokePoint((left + right) / 2, (bottom + top) / 2),
      max(right - left, smallest),
      max(top - bottom, smallest),
    );
  }

  static const double _slimmest = 0.45;

  final StrokePoint _middle;
  final double _width;
  final double _height;

  double across(StrokePoint point) {
    return (point.x - _middle.x) / _width;
  }

  double down(StrokePoint point) {
    return (point.y - _middle.y) / _height;
  }
}

class SignFinder {
  SignFinder(Iterable<SignShape> shapes) {
    for (final shape in shapes) {
      _shapes
          .putIfAbsent(shape.count, () {
            return [];
          })
          .add(shape);
    }
  }

  static const int resultLimit = 12;
  static const double _lostStroke = 0.17;
  static const double _otherOrder = 0.03;

  final Map<int, List<SignShape>> _shapes = {};

  List<String> find(List<List<StrokePoint>> drawn) {
    final strokes = [
      for (final stroke in drawn)
        if (stroke.isNotEmpty) stroke,
    ];
    if (strokes.isEmpty) {
      return const [];
    }
    final shape = SignShape.of('', strokes);
    final spare = strokes.length < 3
        ? 1
        : strokes.length < 8
        ? 2
        : 3;
    final found = <({double score, String sign})>[];
    for (
      var count = max(1, strokes.length - spare);
      count <= strokes.length + spare;
      count += 1
    ) {
      for (final candidate in _shapes[count] ?? const <SignShape>[]) {
        found.add((score: _compare(shape, candidate), sign: candidate.sign));
      }
    }
    found.sort((left, right) {
      return left.score.compareTo(right.score);
    });
    return [for (final result in found.take(resultLimit)) result.sign];
  }

  static double _compare(SignShape drawn, SignShape sign) {
    final width = sign.count;
    final gaps = Float64List(drawn.count * width);
    for (var row = 0; row < drawn.count; row += 1) {
      for (var column = 0; column < width; column += 1) {
        gaps[row * width + column] = drawn.distanceTo(sign, row, column);
      }
    }
    final total = min(
      _inOrder(gaps, drawn.count, width),
      _anyOrder(gaps, drawn.count, width),
    );
    return total / max(drawn.count, width);
  }

  static double _inOrder(Float64List gaps, int height, int width) {
    var previous = Float64List(width + 1);
    for (var column = 1; column <= width; column += 1) {
      previous[column] = column * _lostStroke;
    }
    for (var row = 1; row <= height; row += 1) {
      final current = Float64List(width + 1);
      current[0] = row * _lostStroke;
      for (var column = 1; column <= width; column += 1) {
        final gap = gaps[(row - 1) * width + column - 1];
        current[column] = min(
          previous[column - 1] + gap,
          min(previous[column], current[column - 1]) + _lostStroke,
        );
      }
      previous = current;
    }
    return previous[width];
  }

  static double _anyOrder(Float64List gaps, int height, int width) {
    final used = List.filled(width, false);
    var total = 0.0;
    var matched = 0;
    for (var row = 0; row < height; row += 1) {
      var best = _lostStroke;
      var chosen = -1;
      for (var column = 0; column < width; column += 1) {
        final gap = gaps[row * width + column];
        if (!used[column] && gap < best) {
          best = gap;
          chosen = column;
        }
      }
      total += best;
      if (chosen >= 0) {
        used[chosen] = true;
        matched += 1;
      }
    }
    return total + (width - matched) * _lostStroke + matched * _otherOrder;
  }
}
