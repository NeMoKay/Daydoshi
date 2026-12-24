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
  }) : _examples = examples.toList() {
    _examples.sort((left, right) {
      return left.chinese.length.compareTo(right.chinese.length);
    });
  }

  static const int pointLimit = 6;
  static const int examplesPerPoint = 3;
  static const int _shortestExample = 5;
  static const String _basicPoint = 'basic_order';

  final TextAnalyzer _analyzer;
  final List<WordExample> _examples;
  final Map<int, String> _descriptions = {};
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

  List<WordExample> _examplesOf(GrammarPoint point) {
    return _found.putIfAbsent(point.id, () {
      final result = <WordExample>[];
      for (var index = 0; index < _examples.length; index += 1) {
        if (result.length > examplesPerPoint) {
          break;
        }
        final example = _examples[index];
        final short = example.chinese.length < _shortestExample;
        if (!short && point.fits(_describe(index))) {
          result.add(example);
        }
      }
      return result;
    });
  }

  String _describe(int index) {
    return _descriptions.putIfAbsent(index, () {
      return GrammarPattern.describe(
        _analyzer.analyze(_examples[index].chinese, usesDictionary: false),
      );
    });
  }
}
