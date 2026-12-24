class StoryLine {
  const StoryLine({required this.chinese, required this.translation});

  final String chinese;
  final String translation;
}

class Story {
  const Story({
    required this.id,
    required this.listId,
    required this.title,
    required this.titleTranslation,
    required this.level,
    required this.lines,
  });

  final int id;
  final String listId;
  final String title;
  final String titleTranslation;
  final int level;
  final List<StoryLine> lines;

  String get text {
    return lines.map((line) {
      return line.chinese;
    }).join();
  }
}
