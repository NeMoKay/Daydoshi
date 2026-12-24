import 'grammar_pattern.dart';

class GrammarPoint {
  GrammarPoint({
    required this.id,
    required this.title,
    required this.formula,
    required this.explanation,
    required List<String> patterns,
    this.hides = const [],
  }) : _patterns = patterns.map(GrammarPattern.new).toList();

  final String id;
  final String title;
  final String formula;
  final String explanation;
  final List<String> hides;
  final List<GrammarPattern> _patterns;

  GrammarPattern? patternIn(String description) {
    for (final pattern in _patterns) {
      if (pattern.matches(description)) {
        return pattern;
      }
    }
    return null;
  }

  bool fits(String description) {
    return _patterns.any((pattern) {
      return pattern.matches(description);
    });
  }
}
