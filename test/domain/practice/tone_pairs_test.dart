import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/practice/tone_pairs.dart';
import 'package:shilao/domain/word.dart';

import '../../support/test_storage.dart';

PracticeAnswer _answer(int number, TonePair pair, {required bool passed}) {
  return PracticeAnswer(
    id: '$number',
    kind: PracticeKind.tonePair,
    topic: pair.code,
    passed: passed,
    createdAt: DateTime(2026, 12, 24, 12, number),
  );
}

void main() {
  late TestStorage storage;
  late List<Word> words;

  setUpAll(() async {
    storage = await TestStorage.create();
    words = storage.controller.courseWords.toList();
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  TonePairQuestion questionAbout(String hanzi) {
    return TonePairQuestion(storage.controller.courseWord(hanzi)!);
  }

  bool isRight(String hanzi, int first, int second) {
    final question = questionAbout(hanzi)
      ..choose(first)
      ..choose(second);
    return question.isRight;
  }

  test('два третьих тона засчитываются и по записи, и по звуку', () {
    expect(isRight('你好', 3, 3), isTrue);
    expect(isRight('你好', 2, 3), isTrue);
    expect(isRight('你好', 3, 2), isFalse);
    expect(isRight('你好', 2, 2), isFalse);
  });

  test('обычная пара засчитывается только со своими тонами', () {
    expect(isRight('中国', 1, 2), isTrue);
    expect(isRight('中国', 2, 1), isFalse);
    expect(isRight('爸爸', 4, 5), isTrue);
    expect(isRight('爸爸', 4, 4), isFalse);
  });

  test('первый выбранный тон можно отменить, готовый ответ нет', () {
    final question = questionAbout('中国')..choose(4);
    question.undo();
    expect(question.position, 0);
    question
      ..choose(1)
      ..choose(2)
      ..undo()
      ..choose(4);
    expect(question.answer, const TonePair(1, 2));
    expect(question.isRight, isTrue);
  });

  test('в словах курса встречаются все двадцать пар', () {
    final trainer = TonePairTrainer(words: words, log: PracticeLog());
    expect(TonePair.all, hasLength(20));
    for (final pair in TonePair.all) {
      expect(trainer.wordsOf(pair), greaterThan(3), reason: '$pair');
    }
  });

  test('в уроке двенадцать слов, и пары не идут подряд', () {
    for (var seed = 0; seed < 20; seed += 1) {
      final trainer = TonePairTrainer(
        words: words,
        log: PracticeLog(),
        random: Random(seed),
      );
      final lesson = trainer.lesson();
      expect(lesson, hasLength(TonePairTrainer.lessonSize));
      expect(lesson.map((question) => question.word.id).toSet(), hasLength(12));
      for (var index = 1; index < lesson.length; index += 1) {
        expect(lesson[index].pair, isNot(lesson[index - 1].pair));
      }
    }
  });

  test('можно заниматься одной парой', () {
    const pair = TonePair(2, 3);
    final trainer = TonePairTrainer(words: words, log: PracticeLog());
    final lesson = trainer.lesson(only: pair);
    expect(lesson, hasLength(TonePairTrainer.lessonSize));
    expect(lesson.map((question) => question.pair).toSet(), {pair});
  });

  test('трудная пара попадается чаще лёгкой', () {
    const hard = TonePair(2, 3);
    const easy = TonePair(1, 1);
    final log = PracticeLog([
      for (var number = 0; number < 10; number += 1) ...[
        _answer(number, hard, passed: number == 0),
        _answer(number + 20, easy, passed: true),
      ],
    ]);
    final trainer = TonePairTrainer(words: words, log: log, random: Random(5));
    expect(trainer.weakest, hard);
    expect(trainer.weightOf(hard), greaterThan(trainer.weightOf(easy) * 4));
    var hardCount = 0;
    var easyCount = 0;
    for (var lesson = 0; lesson < 60; lesson += 1) {
      for (final question in trainer.lesson()) {
        hardCount += question.pair == hard ? 1 : 0;
        easyCount += question.pair == easy ? 1 : 0;
      }
    }
    expect(hardCount, greaterThan(easyCount * 2));
  });
}
