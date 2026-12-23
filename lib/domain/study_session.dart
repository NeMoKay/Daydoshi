import 'word.dart';

class StudySession {
  StudySession({required this.title, required List<Word> words})
    : _queue = List.of(words),
      total = words.length;

  static const int repeatDistance = 4;

  final String title;
  final int total;
  final List<Word> _queue;
  final Set<int> _mistakes = {};
  int _finished = 0;

  Word? get current {
    if (_queue.isEmpty) {
      return null;
    }
    return _queue.first;
  }

  int get finished {
    return _finished;
  }

  int get mistakes {
    return _mistakes.length;
  }

  bool get isComplete {
    return _queue.isEmpty;
  }

  void resolveCurrent({required bool passed, required bool settled}) {
    final word = _queue.removeAt(0);
    if (!passed) {
      _mistakes.add(word.id);
    }
    if (settled) {
      _finished += 1;
      return;
    }
    final position = _queue.length < repeatDistance
        ? _queue.length
        : repeatDistance;
    _queue.insert(position, word);
  }

  void skipCurrent() {
    _queue.removeAt(0);
    _finished += 1;
  }
}
