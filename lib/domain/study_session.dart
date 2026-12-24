import 'dart:math';

import 'study_task.dart';
import 'word.dart';

class StudySession {
  StudySession({required this.title, required List<StudyTask> tasks})
    : _queue = List.of(tasks),
      total = tasks.length;

  static const int repeatDistance = 4;

  final String title;
  final int total;
  final List<StudyTask> _queue;
  final Map<int, Word> _words = {};
  final Set<int> _mistakes = {};
  int _finished = 0;
  int _combo = 0;
  int _bestCombo = 0;

  StudyTask? get current {
    if (_queue.isEmpty) {
      return null;
    }
    return _queue.first;
  }

  int get finished {
    return _finished;
  }

  int get finishedWords {
    return _words.length;
  }

  int get mistakes {
    return _mistakes.length;
  }

  int get combo {
    return _combo;
  }

  int get bestCombo {
    return _bestCombo;
  }

  List<Word> get hardWords {
    return _words.values.where((word) {
      return _mistakes.contains(word.id);
    }).toList();
  }

  List<Word> get easyWords {
    return _words.values.where((word) {
      return !_mistakes.contains(word.id);
    }).toList();
  }

  bool get isComplete {
    return _queue.isEmpty;
  }

  void resolveCurrent({required bool passed, required bool settled}) {
    final task = _queue.removeAt(0);
    _words[task.word.id] = task.word;
    _combo = passed ? _combo + 1 : 0;
    _bestCombo = max(_bestCombo, _combo);
    if (!passed) {
      _mistakes.add(task.word.id);
    }
    if (settled) {
      _finished += 1;
      return;
    }
    final position = _queue.length < repeatDistance
        ? _queue.length
        : repeatDistance;
    _queue.insert(position, task);
  }

  void skipCurrentWord() {
    final word = _queue.first.word;
    final before = _queue.length;
    _queue.removeWhere((task) {
      return task.word.id == word.id;
    });
    _finished += before - _queue.length;
  }
}
