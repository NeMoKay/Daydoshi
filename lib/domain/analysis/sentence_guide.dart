import '../word_example.dart';
import 'clause.dart';
import 'grammar_pattern.dart';
import 'grammar_point.dart';
import 'grammar_points.dart';
import 'grammar_use.dart';
import 'sentence.dart';
import 'sentence_part.dart';
import 'text_analyzer.dart';
import 'word_order.dart';
import 'word_role.dart';

class WordNote {
  const WordNote({
    required this.part,
    required this.partOfSpeech,
    required this.role,
  });

  final SentencePart part;
  final String partOfSpeech;
  final WordRole role;
}

class GrammarNote {
  const GrammarNote({
    required this.point,
    required this.use,
    required this.examples,
  });

  final GrammarPoint point;
  final GrammarUse use;
  final List<WordExample> examples;
}

class SentenceGuide {
  SentenceGuide({
    required this._analyzer,
    required Iterable<WordExample> examples,
    required this._moreExamples,
  }) : _examples = _shortFirst(examples);

  static const int pointLimit = 6;
  static const int examplesPerPoint = 3;
  static const int _shortestExample = 5;
  static const String _basicPoint = 'basic_order';

  final TextAnalyzer _analyzer;
  final List<WordExample> _examples;
  final Iterable<WordExample> Function() _moreExamples;
  late final List<WordExample> _spare = _shortFirst(_moreExamples());
  final Map<WordExample, String> _descriptions = {};
  final Map<String, List<WordExample>> _found = {};

  List<WordNote> wordNotes(Sentence sentence) {
    return [
      for (final clause in Clause.split(sentence.parts))
        for (var index = 0; index < clause.parts.length; index += 1)
          WordNote(
            part: clause.parts[index],
            partOfSpeech: clause.partOfSpeech(index),
            role: WordRole.of(clause, index),
          ),
    ];
  }

  List<GrammarPoint> pointsIn(Sentence sentence) {
    final description = GrammarPattern.describe(sentence.parts);
    final fitting = grammarPoints.where((point) {
      return point.fits(description);
    }).toList();
    final hidden = {for (final point in fitting) ...point.hides};
    fitting.removeWhere((point) {
      return hidden.contains(point.id);
    });
    if (fitting.length > 1) {
      fitting.removeWhere((point) {
        return point.id == _basicPoint;
      });
    }
    return fitting.take(pointLimit).toList();
  }

  WordOrder orderOf(Sentence sentence) {
    return WordOrder.of(sentence.parts);
  }

  List<GrammarNote> grammarNotes(Sentence sentence) {
    final description = GrammarPattern.describe(sentence.parts);
    return [
      for (final point in pointsIn(sentence))
        GrammarNote(
          point: point,
          use: GrammarUse.of(point, sentence.parts, description),
          examples: _examplesOf(point)
              .where((example) {
                return example.chinese != sentence.chinese;
              })
              .take(examplesPerPoint)
              .toList(),
        ),
    ];
  }

  List<WordExample> examplesOf(GrammarPoint point) {
    return _examplesOf(point).take(examplesPerPoint).toList();
  }

  List<WordExample> _examplesOf(GrammarPoint point) {
    return _found.putIfAbsent(point.id, () {
      final found = _search(point, _examples);
      return found.isEmpty ? _search(point, _spare) : found;
    });
  }

  List<WordExample> _search(GrammarPoint point, List<WordExample> examples) {
    return examples
        .where((example) {
          return example.chinese.length >= _shortestExample &&
              point.fits(_describe(example));
        })
        .take(examplesPerPoint + 1)
        .toList();
  }

  String _describe(WordExample example) {
    return _descriptions.putIfAbsent(example, () {
      return GrammarPattern.describe(
        _analyzer.analyze(example.chinese, usesDictionary: false),
      );
    });
  }

  static List<WordExample> _shortFirst(Iterable<WordExample> examples) {
    return examples.toList()..sort((left, right) {
      return left.chinese.length.compareTo(right.chinese.length);
    });
  }
}
