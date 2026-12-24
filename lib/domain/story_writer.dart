import 'dart:math';

import 'story.dart';

class StoryWriter {
  StoryWriter({required this.stories, Random? random})
    : _random = random ?? Random();

  static const int _attempts = 80;
  static const double _freshness = 1.5;
  static const double _repetition = 0.4;

  final List<Story> stories;
  final Random _random;

  StoryVersion write({
    required List<Story> candidates,
    required Set<String> words,
    required Set<String> read,
    required String current,
  }) {
    final readLines = _linesOf(read);
    final currentStory = StoryVersion.parse(current, stories)?.story;
    final options = <String, StoryVersion>{};
    for (var attempt = 0; attempt < _attempts; attempt += 1) {
      final version = _compose(candidates[_random.nextInt(candidates.length)]);
      if (version.code != current) {
        options[version.code] = version;
      }
    }
    final found = {
      for (final version in options.values) version: version.wordsFrom(words),
    };
    final useful = _prefer(options.values.toList(), (version) {
      return found[version]! > 0;
    });
    final choice = _prefer(useful, (version) {
      return !read.contains(version.code);
    });
    final most = found.values.fold(1, max);
    double value(StoryVersion version) {
      final fresh = version.lines.where((line) {
        return !readLines.contains(line.code);
      }).length;
      final repeats = identical(version.story, currentStory);
      return found[version]! / most +
          _freshness * fresh / version.lines.length -
          (repeats ? _repetition : 0);
    }

    return choice.reduce((best, version) {
      return value(version) > value(best) ? version : best;
    });
  }

  static List<StoryVersion> _prefer(
    List<StoryVersion> versions,
    bool Function(StoryVersion version) test,
  ) {
    final chosen = versions.where(test).toList();
    return chosen.isEmpty ? versions : chosen;
  }

  StoryVersion _compose(Story story) {
    final chosen = <StoryVariant>[];
    for (final options in story.choices.values) {
      final place = _random.nextInt(options.length + 1);
      if (place < options.length) {
        chosen.add(options[place]);
      }
    }
    return StoryVersion(story, chosen);
  }

  Set<String> _linesOf(Set<String> read) {
    return {
      for (final code in read)
        ...?StoryVersion.parse(code, stories)?.lines.map((line) {
          return line.code;
        }),
    };
  }
}
