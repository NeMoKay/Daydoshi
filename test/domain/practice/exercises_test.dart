import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/study_controller.dart';
import 'package:shilao/domain/analysis/sentence_part.dart';
import 'package:shilao/domain/practice/gap_exercise.dart';
import 'package:shilao/domain/practice/mock_exam.dart';
import 'package:shilao/domain/practice/phrase_exercise.dart';
import 'package:shilao/domain/word_example.dart';

import '../../support/test_storage.dart';

SentencePart _part(String text, WordKind kind) {
  return SentencePart(text: text, kinds: [kind]);
}

PhraseExercise _exercise(List<SentencePart> parts, {int seed = 1}) {
  return PhraseExercise(
    example: WordExample(
      wordId: 1,
      chinese: parts.map((part) => part.text).join(),
      pinyin: '',
      translation: '',
      parts: [for (final part in parts) part.text],
    ),
    parts: parts,
    random: Random(seed),
  );
}

void _build(PhraseExercise exercise, List<String> order) {
  while (exercise.placed.isNotEmpty) {
    exercise.takeLast();
  }
  for (final text in order) {
    final index =
        [for (var place = 0; place < exercise.tiles.length; place += 1) place]
            .firstWhere((place) {
              return exercise.tiles[place].text == text &&
                  !exercise.isPlaced(place);
            });
    exercise.place(index);
  }
}

List<String> _texts(PhraseExercise exercise) {
  return [for (final tile in exercise.answer) tile.text];
}

void _answerRight(ExamQuestion question) {
  final phrase = question.phrase;
  if (phrase == null) {
    question.chosen = question.answer;
  } else {
    _build(phrase, _texts(phrase));
  }
}

void main() {
  late TestStorage storage;

  setUpAll(() async {
    storage = await TestStorage.create();
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  group('фраза из слов', () {
    final today = [
      _part('我', WordKind.pronoun),
      _part('今天', WordKind.time),
      _part('去', WordKind.verb),
      _part('学校', WordKind.noun),
      const SentencePart(text: '。'),
    ];

    test('слово времени может стоять и до подлежащего, и после', () {
      final exercise = _exercise(today);
      _build(exercise, ['我', '今天', '去', '学校']);
      expect(exercise.isRight, isTrue);
      _build(exercise, ['今天', '我', '去', '学校']);
      expect(exercise.isRight, isTrue);
      _build(exercise, ['我', '去', '学校', '今天']);
      expect(exercise.isRight, isFalse);
      expect(exercise.rightStart, 1);
    });

    test('слова лежат не в готовом порядке', () {
      for (var seed = 0; seed < 100; seed += 1) {
        final exercise = _exercise(today, seed: seed);
        _build(exercise, [for (final tile in exercise.tiles) tile.text]);
        expect(exercise.isRight, isFalse);
      }
    });

    test('слово можно переставить и убрать', () {
      final exercise = _exercise(today);
      _build(exercise, ['我', '去', '今天', '学校']);
      exercise.move(2, 1);
      expect(exercise.isRight, isTrue);
      exercise.takeBack(exercise.placed.first);
      expect(exercise.isFull, isFalse);
      expect(exercise.isRight, isFalse);
      expect(exercise.placedTiles.map((tile) => tile.text), ['今天', '去', '学校']);
    });

    test('лишнее слово не помещается в полную фразу', () {
      final exercise = _exercise(today);
      _build(exercise, ['我', '今天', '去', '学校']);
      for (var index = 0; index < exercise.tiles.length; index += 1) {
        exercise.place(index);
      }
      expect(exercise.placed, hasLength(4));
      expect(exercise.isRight, isTrue);
    });
  });

  for (final level in StudyController.levels) {
    test('HSK $level: фразы и диктант собираются по образцу', () {
      final practice = storage.controller.practice;
      final phrases = practice.phrases(level);
      final dictation = practice.dictation(level);
      expect(phrases, hasLength(8));
      expect(dictation, hasLength(8));
      for (final exercise in [...phrases, ...dictation]) {
        _build(exercise, _texts(exercise));
        expect(exercise.isRight, isTrue, reason: exercise.example.chinese);
      }
      for (final exercise in dictation) {
        final strangers = exercise.tiles.length - exercise.answer.length;
        expect(strangers, 3, reason: exercise.example.chinese);
      }
    });

    test('HSK $level: фразы для чтения вслух не длиннее одного дыхания', () {
      final exercises = storage.controller.practice.speaking(level);
      final sizes = [
        for (final exercise in exercises) exercise.phrase.signs.length,
      ];
      expect(sizes, hasLength(8));
      expect(sizes.first, greaterThanOrEqualTo(3));
      expect(sizes.last, lessThanOrEqualTo(14));
      expect(sizes, List.of(sizes)..sort());
    });

    test('HSK $level: в пропуск подходит одно слово из четырёх', () {
      final gaps = storage.controller.practice.gaps(level);
      expect(gaps, hasLength(8));
      for (final gap in gaps) {
        final sentence = gap.example.chinese;
        expect('${gap.before}${gap.word.hanzi}${gap.after}', sentence);
        expect(gap.options, hasLength(GapExercise.optionCount));
        expect(gap.options, contains(gap.word));
        expect(gap.options.map((word) => word.hanzi).toSet(), hasLength(4));
        for (final other in gap.options) {
          if (other != gap.word) {
            expect(sentence, isNot(contains(other.hanzi)));
            expect(other.gloss, isNot(gap.word.gloss));
          }
        }
      }
    });

    test('HSK $level: неверные варианты похожи на верный', () {
      final words = storage.controller.levelList(level).words;
      final nouns = words.where((word) {
        return WordKind.parse(word.kinds).first == WordKind.noun;
      });
      final glosses = {for (final word in nouns) word.gloss};
      for (final word in nouns.take(20)) {
        final question = MockExam.wordQuestion(
          part: ExamPart.reading,
          word: word,
          pool: words,
          random: Random(word.id),
        )!;
        expect(question.options[question.answer], word.gloss);
        expect(glosses, containsAll(question.options));
      }
    });

    test('HSK $level: на вопрос о слове нет двух верных ответов', () {
      final words = storage.controller.levelList(level).words;
      for (final word in words.take(60)) {
        final question = MockExam.wordQuestion(
          part: ExamPart.wordByEar,
          word: word,
          pool: words,
          random: Random(word.id),
        )!;
        final same = words.where((other) {
          return question.options.contains(other.gloss) &&
              other.gloss != word.gloss &&
              other.sharesSenseWith(word);
        });
        expect(same, isEmpty, reason: word.hanzi);
      }
    });

    test('HSK $level: экзамен собран по плану и честно считает баллы', () {
      final exam = storage.controller.practice.exam(level);
      expect(exam.questions, hasLength(MockExam.size));
      expect({
        for (final result in exam.results) result.part: result.total,
      }, MockExam.plan);
      expect(exam.score, 0);
      expect(exam.isPassed, isFalse);
      for (final question in exam.questions) {
        if (question.phrase == null) {
          expect(question.options.toSet(), hasLength(MockExam.optionCount));
        }
        _answerRight(question);
        expect(question.isRight, isTrue);
      }
      expect(exam.answered, MockExam.size);
      expect(exam.score, 100);
      expect(exam.mistakes, isEmpty);
      final wrong = exam.questions.where((question) {
        return question.phrase == null;
      });
      for (final question in wrong.take(10)) {
        question.chosen = (question.answer + 1) % question.options.length;
      }
      expect(exam.score, 60);
      expect(exam.isPassed, isTrue);
      expect(exam.mistakes, hasLength(10));
    });
  }
}
