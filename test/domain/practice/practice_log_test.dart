import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/calendar_day.dart';
import 'package:shilao/domain/practice/practice_log.dart';

PracticeAnswer _answer(
  String id, {
  PracticeKind kind = PracticeKind.phrase,
  String topic = '1',
  bool passed = true,
  DateTime? at,
}) {
  return PracticeAnswer(
    id: id,
    kind: kind,
    topic: topic,
    passed: passed,
    createdAt: at ?? DateTime(2026, 12, 24, 12),
  );
}

void main() {
  test('один и тот же ответ считается один раз', () {
    final log = PracticeLog([_answer('a'), _answer('a'), _answer('b')]);
    expect(log.of(PracticeKind.phrase).answers, 2);
    expect(log.about(PracticeKind.phrase, '1').answers, 2);
    expect(log.answersOn(CalendarDay.of(DateTime(2026, 12, 24))), 2);
  });

  test('доля верных считается по последним десяти ответам', () {
    final log = PracticeLog([
      for (var number = 0; number < 30; number += 1)
        _answer(
          '$number',
          passed: number >= 25,
          at: DateTime(2026, 12, 24, 12, number),
        ),
    ]);
    final count = log.of(PracticeKind.phrase);
    expect(count.answers, 30);
    expect(count.passed, 5);
    expect(count.share, 0.5);
    expect(log.of(PracticeKind.gap).share, isNull);
  });

  test('ответы складываются по времени, а не по порядку в файле', () {
    final late = _answer('late', at: DateTime(2026, 12, 25));
    final early = _answer('early', passed: false, at: DateTime(2026, 12, 23));
    final log = PracticeLog([late, early]);
    expect(log.days, {
      CalendarDay.of(DateTime(2026, 12, 23)),
      CalendarDay.of(DateTime(2026, 12, 25)),
    });
    expect(log.of(PracticeKind.phrase).share, 0.5);
  });

  test('найденный сюрприз не считается учебным днём', () {
    final log = PracticeLog([
      _answer('a', kind: PracticeKind.surprise, topic: 'head'),
    ]);
    expect(log.of(PracticeKind.surprise).answers, 1);
    expect(log.days, isEmpty);
  });

  test('вопрос о теме без ответов не заводит эту тему', () {
    final log = PracticeLog([_answer('a', topic: 'hsk1:80')]);
    expect(log.about(PracticeKind.phrase, 'другая').answers, 0);
    expect(log.topicsOf(PracticeKind.phrase), ['hsk1:80']);
    expect(log.topicsOf(PracticeKind.exam), isEmpty);
  });
}
