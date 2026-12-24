import 'dart:math';

class TokenDictionary {
  TokenDictionary(String source) {
    final lines = source.split('\n');
    for (var id = 0; id < lines.length; id += 1) {
      final [token, score] = lines[id].split('\t');
      _tokens.add(token);
      _scores.add(double.parse(score));
      _ids.putIfAbsent(token, () {
        return id;
      });
      _longest = max(_longest, token.length);
      _lowest = min(_lowest, _scores.last);
    }
  }

  static const int end = 0;
  static const int unknown = 1;
  static const String _wordStart = '▁';
  static const double _unknownPenalty = 10;
  static const int _wideStart = 0xff01;
  static const int _wideEnd = 0xff5e;
  static const int _wideShift = 0xfee0;

  final List<String> _tokens = [];
  final List<double> _scores = [];
  final Map<String, int> _ids = {};
  int _longest = 1;
  double _lowest = 0;

  int get start {
    return _tokens.length - 1;
  }

  List<int> encode(String text) {
    final words = _narrow(text).split(RegExp(r'\s+')).where((word) {
      return word.isNotEmpty;
    });
    return [for (final word in words) ..._split('$_wordStart$word'), end];
  }

  String decode(List<int> ids) {
    return [
      for (final id in ids)
        if (id != end && id != unknown && id != start) _tokens[id],
    ].join().replaceAll(_wordStart, ' ').trim();
  }

  static String _narrow(String text) {
    return String.fromCharCodes(
      text.runes.map((code) {
        final wide = code >= _wideStart && code <= _wideEnd;
        return wide ? code - _wideShift : code;
      }),
    );
  }

  List<int> _split(String word) {
    final best = List<double>.filled(word.length + 1, double.negativeInfinity);
    final from = List<int>.filled(word.length + 1, 0);
    final chosen = List<int>.filled(word.length + 1, unknown);
    best[0] = 0;
    for (var end = 1; end <= word.length; end += 1) {
      for (var start = max(0, end - _longest); start < end; start += 1) {
        var id = _ids[word.substring(start, end)];
        if (id == null && end - start > 1) {
          continue;
        }
        id ??= unknown;
        final score = id == unknown ? _lowest - _unknownPenalty : _scores[id];
        if (best[start] + score > best[end]) {
          best[end] = best[start] + score;
          from[end] = start;
          chosen[end] = id;
        }
      }
    }
    final result = <int>[];
    for (var end = word.length; end > 0; end = from[end]) {
      if (chosen[end] != unknown || result.isEmpty || result.last != unknown) {
        result.add(chosen[end]);
      }
    }
    return result.reversed.toList();
  }
}
