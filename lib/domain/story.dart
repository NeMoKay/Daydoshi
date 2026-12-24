class StoryLine {
  const StoryLine({
    required this.code,
    required this.chinese,
    required this.translation,
  });

  final String code;
  final String chinese;
  final String translation;
}

class StoryVariant {
  const StoryVariant({
    required this.number,
    required this.firstLine,
    required this.lastLine,
    required this.title,
    required this.titleTranslation,
    required this.lines,
  });

  final int number;
  final int firstLine;
  final int lastLine;
  final String title;
  final String titleTranslation;
  final List<StoryLine> lines;
}

class Story {
  const Story({
    required this.id,
    required this.listId,
    required this.title,
    required this.titleTranslation,
    required this.level,
    required this.lines,
    required this.variants,
  });

  final int id;
  final String listId;
  final String title;
  final String titleTranslation;
  final int level;
  final List<StoryLine> lines;
  final List<StoryVariant> variants;

  Iterable<StoryLine> get allLines sync* {
    yield* lines;
    for (final variant in variants) {
      yield* variant.lines;
    }
  }

  Map<int, List<StoryVariant>> get choices {
    final result = <int, List<StoryVariant>>{};
    for (final variant in variants) {
      result
          .putIfAbsent(variant.firstLine, () {
            return [];
          })
          .add(variant);
    }
    return result;
  }
}

class StoryVersion {
  StoryVersion(this.story, List<StoryVariant> variants)
    : variants = [...variants]
        ..sort((left, right) {
          return left.firstLine.compareTo(right.firstLine);
        });

  static StoryVersion? parse(String code, List<Story> stories) {
    final [id, ...numbers] = code.split(RegExp('[:,]'));
    for (final story in stories) {
      if ('${story.id}' == id) {
        return StoryVersion(
          story,
          story.variants.where((variant) {
            return numbers.contains('${variant.number}');
          }).toList(),
        );
      }
    }
    return null;
  }

  final Story story;
  final List<StoryVariant> variants;

  String get code {
    if (variants.isEmpty) {
      return '${story.id}';
    }
    final numbers = variants.map((variant) {
      return variant.number;
    });
    return '${story.id}:${numbers.join(',')}';
  }

  StoryVariant? get _named {
    for (final variant in variants) {
      if (variant.title.isNotEmpty) {
        return variant;
      }
    }
    return null;
  }

  String get title {
    return _named?.title ?? story.title;
  }

  String get titleTranslation {
    return _named?.titleTranslation ?? story.titleTranslation;
  }

  late final List<StoryLine> lines = _compose();

  List<StoryLine> _compose() {
    final result = <StoryLine>[];
    var next = 1;
    for (final variant in variants) {
      result
        ..addAll(story.lines.sublist(next - 1, variant.firstLine - 1))
        ..addAll(variant.lines);
      next = variant.lastLine + 1;
    }
    return result..addAll(story.lines.sublist(next - 1));
  }

  int wordsFrom(Set<String> words) {
    final text = lines
        .map((line) {
          return line.chinese;
        })
        .join('\n');
    return words.where(text.contains).length;
  }
}
