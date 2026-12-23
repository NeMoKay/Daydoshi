import 'study_event.dart';
import 'word.dart';

class StudyTask {
  const StudyTask({required this.word, required this.mode});

  final Word word;
  final StudyMode mode;

  @override
  bool operator ==(Object other) {
    return other is StudyTask && other.word.id == word.id && other.mode == mode;
  }

  @override
  int get hashCode {
    return Object.hash(word.id, mode);
  }
}
