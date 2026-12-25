import '../calendar_day.dart';

enum PracticeKind { tonePair, phrase, gap, hearing, speaking, exam, surprise }

class PracticeAnswer {
  const PracticeAnswer({
    required this.id,
    required this.kind,
    required this.topic,
    required this.passed,
    required this.createdAt,
  });

  final String id;
  final PracticeKind kind;
  final String topic;
  final bool passed;
  final DateTime createdAt;
}

class PracticeCount {
  static const int recentSize = 10;

  final List<bool> _recent = [];
  int _answers = 0;
  int _passed = 0;

  int get answers {
    return _answers;
  }

  int get passed {
    return _passed;
  }

  double? get share {
    if (_recent.isEmpty) {
      return null;
    }
    final right = _recent.where((passed) {
      return passed;
    });
    return right.length / _recent.length;
  }

  void add({required bool passed}) {
    _answers += 1;
    if (passed) {
      _passed += 1;
    }
    _recent.add(passed);
    if (_recent.length > recentSize) {
      _recent.removeAt(0);
    }
  }
}

class PracticeLog {
  PracticeLog([Iterable<PracticeAnswer> answers = const []]) {
    final ordered = answers.toList();
    ordered.sort((left, right) {
      return left.createdAt.compareTo(right.createdAt);
    });
    ordered.forEach(add);
  }

  final Map<PracticeKind, PracticeCount> _kinds = {};
  final Map<PracticeKind, Map<String, PracticeCount>> _topics = {};
  final Map<CalendarDay, int> _days = {};
  final Set<String> _added = {};

  void add(PracticeAnswer answer) {
    if (!_added.add(answer.id)) {
      return;
    }
    of(answer.kind).add(passed: answer.passed);
    about(answer.kind, answer.topic).add(passed: answer.passed);
    if (answer.kind == PracticeKind.surprise) {
      return;
    }
    final day = CalendarDay.of(answer.createdAt);
    _days[day] = answersOn(day) + 1;
  }

  PracticeCount of(PracticeKind kind) {
    return _kinds.putIfAbsent(kind, PracticeCount.new);
  }

  PracticeCount about(PracticeKind kind, String topic) {
    return _topics
        .putIfAbsent(kind, () {
          return {};
        })
        .putIfAbsent(topic, PracticeCount.new);
  }

  Iterable<String> topicsOf(PracticeKind kind) {
    final topics = _topics[kind] ?? const {};
    return topics.keys.where((topic) {
      return topics[topic]!.answers > 0;
    });
  }

  int answersOn(CalendarDay day) {
    return _days[day] ?? 0;
  }

  Set<CalendarDay> get days {
    return _days.keys.toSet();
  }
}
