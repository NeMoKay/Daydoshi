import 'package:daydoshi/domain/study_event.dart';
import 'package:daydoshi/domain/study_session.dart';
import 'package:daydoshi/domain/study_task.dart';
import 'package:daydoshi/domain/word.dart';
import 'package:flutter_test/flutter_test.dart';

StudyTask task(int id, [StudyMode mode = StudyMode.meaning]) {
  return StudyTask(
    word: Word(
      id: id,
      hanzi: '字$id',
      traditional: '字$id',
      pinyin: 'zì',
      level: 1,
      gloss: 'иероглиф',
    ),
    mode: mode,
  );
}

void main() {
  test('невыученное слово возвращается через четыре карточки', () {
    final session = StudySession(title: 'Урок', tasks: List.generate(8, task));
    session.resolveCurrent(passed: false, settled: false);
    final order = <int>[];
    for (var step = 0; step < 5; step += 1) {
      order.add(session.current!.word.id);
      session.resolveCurrent(passed: true, settled: true);
    }
    expect(order, [1, 2, 3, 4, 0]);
    expect(session.finished, 5);
    expect(session.mistakes, 1);
  });

  test('известное слово уходит из урока вместе со всеми заданиями', () {
    final session = StudySession(
      title: 'Урок',
      tasks: [task(1), task(2), task(1, StudyMode.writing)],
    );
    session.resolveCurrent(passed: true, settled: false);
    session.resolveCurrent(passed: true, settled: true);
    expect(session.current!.word.id, 1);
    session.skipCurrentWord();
    expect(session.isComplete, isTrue);
    expect(session.finished, 3);
    expect(session.current, isNull);
  });
}
