import 'dart:math';

import '../analysis/sentence_part.dart';
import '../word.dart';
import '../word_example.dart';
import 'gap_exercise.dart';
import 'phrase_exercise.dart';

enum ExamPart {
  wordByEar('Слова на слух'),
  phraseByEar('Фразы на слух'),
  reading('Чтение'),
  gap('Пропуски'),
  order('Порядок слов');

  const ExamPart(this.title);

  final String title;

  bool get isListening {
    return this == wordByEar || this == phraseByEar;
  }
}

class ExamQuestion {
  ExamQuestion.choice({
    required this.part,
    required this.options,
    required this.answer,
    this.word,
    this.example,
    this.gap,
  }) : phrase = null;

  ExamQuestion.order(PhraseExercise this.phrase)
    : part = ExamPart.order,
      options = const [],
      answer = 0,
      word = null,
      example = phrase.example,
      gap = null;

  final ExamPart part;
  final List<String> options;
  final int answer;
  final Word? word;
  final WordExample? example;
  final GapExercise? gap;
  final PhraseExercise? phrase;
  int? chosen;

  bool get isAnswered {
    return chosen != null || (phrase?.isFull ?? false);
  }

  bool get isRight {
    final phrase = this.phrase;
    if (phrase != null) {
      return phrase.isRight;
    }
    return chosen == answer;
  }
}

class ExamPartResult {
  const ExamPartResult({
    required this.part,
    required this.right,
    required this.total,
  });

  final ExamPart part;
  final int right;
  final int total;
}

class MockExam {
  MockExam({required this.level, required this.questions});

  static const Map<ExamPart, int> plan = {
    ExamPart.wordByEar: 6,
    ExamPart.phraseByEar: 4,
    ExamPart.reading: 6,
    ExamPart.gap: 5,
    ExamPart.order: 4,
  };
  static const int passMark = 60;
  static const Duration timeLimit = Duration(minutes: 15);
  static const int optionCount = 4;

  static final int size = plan.values.fold(0, (sum, count) {
    return sum + count;
  });

  final int level;
  final List<ExamQuestion> questions;

  int get right {
    return questions.where((question) {
      return question.isRight;
    }).length;
  }

  int get score {
    if (questions.isEmpty) {
      return 0;
    }
    return (right * 100 / questions.length).round();
  }

  bool get isPassed {
    return score >= passMark;
  }

  int get answered {
    return questions.where((question) {
      return question.isAnswered;
    }).length;
  }

  List<ExamPartResult> get results {
    return [
      for (final part in ExamPart.values)
        if (_questionsOf(part).isNotEmpty)
          ExamPartResult(
            part: part,
            right: _questionsOf(part).where((question) {
              return question.isRight;
            }).length,
            total: _questionsOf(part).length,
          ),
    ];
  }

  List<ExamQuestion> _questionsOf(ExamPart part) {
    return questions.where((question) {
      return question.part == part;
    }).toList();
  }

  List<ExamQuestion> get mistakes {
    return questions.where((question) {
      return !question.isRight;
    }).toList();
  }

  static ExamQuestion? wordQuestion({
    required ExamPart part,
    required Word word,
    required Iterable<Word> pool,
    required Random random,
  }) {
    final others = <Word>[];
    final mixed = pool.toList()..shuffle(random);
    mixed.sort((left, right) {
      return _strangeness(word, left).compareTo(_strangeness(word, right));
    });
    for (final other in mixed) {
      final repeated = [word, ...others].any((option) {
        return option.sharesSenseWith(other) ||
            option.hanzi == other.hanzi ||
            option.pinyin == other.pinyin;
      });
      if (!repeated) {
        others.add(other);
      }
      if (others.length == optionCount - 1) {
        break;
      }
    }
    if (others.length < optionCount - 1) {
      return null;
    }
    final options = [
      for (final option in [word, ...others]) option.gloss,
    ]..shuffle(random);
    return ExamQuestion.choice(
      part: part,
      options: options,
      answer: options.indexOf(word.gloss),
      word: word,
    );
  }

  static int _strangeness(Word word, Word other) {
    final kind = WordKind.parse(word.kinds).first;
    final sameKind = WordKind.parse(other.kinds).first == kind;
    final sameLength = word.hanzi.length == other.hanzi.length;
    return (sameKind ? 0 : 2) + (sameLength ? 0 : 1);
  }

  static ExamQuestion? phraseQuestion({
    required WordExample example,
    required Iterable<WordExample> pool,
    required Random random,
  }) {
    final similar = pool.where((other) {
      return other.translation != example.translation;
    }).toList()..shuffle(random);
    similar.sort((left, right) {
      return _difference(example, left).compareTo(_difference(example, right));
    });
    final others = {
      for (final other in similar.take(optionCount - 1)) other.translation,
    };
    if (others.length < optionCount - 1) {
      return null;
    }
    final options = [example.translation, ...others]..shuffle(random);
    return ExamQuestion.choice(
      part: ExamPart.phraseByEar,
      options: options,
      answer: options.indexOf(example.translation),
      example: example,
    );
  }

  static int _difference(WordExample left, WordExample right) {
    final common = left.parts.toSet().intersection(right.parts.toSet()).length;
    final length = (left.chinese.length - right.chinese.length).abs();
    return length - common * 3;
  }
}
