import '../data/content_repository.dart';
import '../domain/sign_breakdown.dart';
import '../domain/sign_finder.dart';
import '../domain/strokes.dart';
import '../domain/syllable.dart';
import '../domain/word.dart';

class SignSample {
  const SignSample({
    required this.sign,
    required this.reading,
    required this.word,
  });

  final String sign;
  final String reading;
  final Word word;
}

class SignStudio {
  SignStudio({required this._content, required this._words});

  final ContentRepository _content;
  final Iterable<Word> _words;

  late final Map<String, String> _names = _content.loadPartNames();
  late final Map<String, SignSample> _samples = _collectSamples();
  late final Map<String, List<String>> _signsByPart = _collectSigns();
  late final SignFinder _finder = SignFinder(_content.loadSignShapes());
  final Map<String, SignBreakdown?> _breakdowns = {};
  final Map<String, String> _readings = {};

  SignBreakdown? breakdownOf(String sign) {
    return _breakdowns.putIfAbsent(sign, () {
      return _content.loadBreakdown(sign, _names);
    });
  }

  List<SignBreakdown> breakdownsOf(Word word) {
    return [
      for (final sign in word.characters.toSet())
        if (breakdownOf(sign) case final breakdown?)
          if (breakdown.hasParts || breakdown.note.isNotEmpty) breakdown,
    ];
  }

  void prepareFinder() {
    _finder;
  }

  List<String> signsLike(List<List<StrokePoint>> drawn) {
    return _finder.find(drawn);
  }

  String readingOf(String sign) {
    return _readings.putIfAbsent(sign, () {
      final sample = _samples[sign];
      if (sample != null) {
        return sample.reading;
      }
      final readings = _content.findEntry(sign)?.pinyin ?? '';
      return readings.split(',').first;
    });
  }

  List<SignSample> signsWith(String part) {
    return [
      for (final sign in _signsByPart[part] ?? const <String>[])
        ?_samples[sign],
    ];
  }

  Map<String, SignSample> _collectSamples() {
    final samples = <String, SignSample>{};
    final values = <String, int>{};
    for (final word in _words) {
      final signs = word.characters;
      final syllables = Syllable.split(word.pinyin, count: signs.length);
      if (syllables.length != signs.length) {
        continue;
      }
      for (var index = 0; index < signs.length; index += 1) {
        final sign = signs[index];
        final value = _valueOf(sign, word, syllables[index]);
        if (value <= (values[sign] ?? -1)) {
          continue;
        }
        values[sign] = value;
        samples[sign] = SignSample(
          sign: sign,
          reading: syllables[index].text,
          word: word,
        );
      }
    }
    return samples;
  }

  static int _valueOf(String sign, Word word, Syllable syllable) {
    if (syllable.tone == Syllable.neutralTone) {
      return 0;
    }
    return word.hanzi == sign ? 2 : 1;
  }

  Map<String, List<String>> _collectSigns() {
    final partsOf = _content.loadSignParts();
    final signs = <String, List<String>>{};
    for (final sign in _samples.keys) {
      final parts = {
        sign,
        for (final rune in (partsOf[sign] ?? '').runes)
          String.fromCharCode(rune),
      };
      for (final part in parts) {
        signs
            .putIfAbsent(part, () {
              return [];
            })
            .add(sign);
      }
    }
    return signs;
  }
}
