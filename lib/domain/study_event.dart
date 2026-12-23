enum StudyMode { meaning, tones, writing, pronunciation }

enum StudyEventKind { answer, markKnown, unmarkKnown }

class StudyEvent {
  const StudyEvent({
    required this.id,
    required this.wordId,
    required this.kind,
    required this.mode,
    required this.passed,
    required this.createdAt,
  });

  final String id;
  final int wordId;
  final StudyEventKind kind;
  final StudyMode mode;
  final bool passed;
  final DateTime createdAt;
}
