import 'dart:math';
import 'dart:typed_data';

abstract interface class SequenceModel {
  Future<void> read(List<int> source);

  Future<List<Float32List>> predict(List<List<int>> beginnings);
}

class _Beam {
  const _Beam(this.tokens, this.score);

  final List<int> tokens;
  final double score;

  double get average {
    return score / max(1, tokens.length - 1);
  }
}

class SequenceSearch {
  const SequenceSearch({required this.start, required this.end});

  static const int width = 4;
  static const int limit = 96;

  final int start;
  final int end;

  Future<List<int>> translate(SequenceModel model, List<int> source) async {
    await model.read(source);
    var live = [
      _Beam([start], 0),
    ];
    final finished = <_Beam>[];
    for (var step = 0; step < limit; step += 1) {
      final scores = await model.predict([
        for (final beam in live) beam.tokens,
      ]);
      final options = <_Beam>[
        for (var index = 0; index < live.length; index += 1)
          ..._continuations(live[index], scores[index]),
      ];
      options.sort((left, right) {
        return right.score.compareTo(left.score);
      });
      live = [];
      for (final option in options.take(width * 2)) {
        if (option.tokens.last == end) {
          finished.add(option);
        } else if (live.length < width) {
          live.add(option);
        }
      }
      finished.sort((left, right) {
        return right.average.compareTo(left.average);
      });
      if (live.isEmpty || _isSettled(finished, live.first)) {
        break;
      }
    }
    return (finished.isEmpty ? live : finished).first.tokens;
  }

  static bool _isSettled(List<_Beam> finished, _Beam leader) {
    return finished.length >= width &&
        finished[width - 1].average >= leader.average;
  }

  List<_Beam> _continuations(_Beam beam, Float32List scores) {
    final best = <int>[];
    var highest = double.negativeInfinity;
    for (var token = 0; token < scores.length; token += 1) {
      if (token == start) {
        continue;
      }
      final score = scores[token];
      highest = max(highest, score);
      if (best.length == width && score <= scores[best.last]) {
        continue;
      }
      var place = best.length;
      while (place > 0 && scores[best[place - 1]] < score) {
        place -= 1;
      }
      best.insert(place, token);
      if (best.length > width) {
        best.removeLast();
      }
    }
    var sum = 0.0;
    for (var token = 0; token < scores.length; token += 1) {
      if (token != start) {
        sum += exp(scores[token] - highest);
      }
    }
    final total = highest + log(sum);
    return [
      for (final token in best)
        _Beam([...beam.tokens, token], beam.score + scores[token] - total),
    ];
  }
}
