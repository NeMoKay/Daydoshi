import 'package:daydoshi/domain/study_session.dart';
import 'package:daydoshi/domain/word.dart';
import 'package:flutter_test/flutter_test.dart';

Word word(int id) {
  return Word(
    id: id,
    hanzi: '字$id',
    traditional: '字$id',
    pinyin: 'zì',
    level: 1,
    gloss: 'иероглиф',
    exampleChinese: '',
    examplePinyin: '',
    exampleTranslation: '',
  );
}

void main() {
  test('невыученное слово возвращается через четыре карточки', () {
    final session = StudySession(title: 'Урок', words: List.generate(8, word));
    session.resolveCurrent(passed: false, settled: false);
    final order = <int>[];
    for (var step = 0; step < 5; step += 1) {
      order.add(session.current!.id);
      session.resolveCurrent(passed: true, settled: true);
    }
    expect(order, [1, 2, 3, 4, 0]);
    expect(session.finished, 5);
    expect(session.mistakes, 1);
  });

  test('урок заканчивается, когда все слова пройдены', () {
    final session = StudySession(title: 'Урок', words: [word(1)]);
    session.resolveCurrent(passed: true, settled: false);
    expect(session.current!.id, 1);
    session.skipCurrent();
    expect(session.isComplete, isTrue);
    expect(session.current, isNull);
  });
}
