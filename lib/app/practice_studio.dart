import 'dart:math';

import '../domain/analysis/sentence_part.dart';
import '../domain/analysis/text_analyzer.dart';
import '../domain/practice/gap_exercise.dart';
import '../domain/practice/mock_exam.dart';
import '../domain/practice/phrase_exercise.dart';
import '../domain/practice/practice_log.dart';
import '../domain/practice/speaking_exercise.dart';
import '../domain/practice/tone_pairs.dart';
import '../domain/word.dart';
import '../domain/word_example.dart';

class PracticeStudio {
  PracticeStudio({
    required Iterable<Word> words,
    required this._analyzer,
    required this._exampleOf,
    required this._log,
    required this._isStarted,
    Random? random,
  }) : _words = words.toList(),
       _random = random ?? Random();

  static const int lessonSize = 8;
  static const int extraTiles = 3;
  static const double _startedWeight = 5;
  static const double _passedWeight = 0.25;

  final List<Word> _words;
  final TextAnalyzer _analyzer;
  final WordExample Function(Word word) _exampleOf;
  final PracticeLog Function() _log;
  final bool Function(Word word) _isStarted;
  final Random _random;

  List<Word> wordsUpTo(int level) {
    return _words.where((word) {
      return word.level <= level;
    }).toList();
  }

  TonePairTrainer tonePairs(int level) {
    return TonePairTrainer(
      words: wordsUpTo(level),
      log: _log(),
      random: _random,
    );
  }

  List<PhraseExercise> phrases(int level) {
    return _phrases(level, kind: PracticeKind.phrase, extra: 0);
  }

  List<PhraseExercise> dictation(int level) {
    return _phrases(level, kind: PracticeKind.hearing, extra: extraTiles);
  }

  List<PhraseExercise> _phrases(
    int level, {
    required PracticeKind kind,
    required int extra,
  }) {
    final exercises = <PhraseExercise>[];
    for (final word in _mixed(wordsUpTo(level), kind)) {
      final exercise = _phraseOf(word, extra: extra);
      if (exercise != null) {
        exercises.add(exercise);
      }
      if (exercises.length == lessonSize) {
        break;
      }
    }
    exercises.sort((left, right) {
      return left.answer.length.compareTo(right.answer.length);
    });
    return exercises;
  }

  PhraseExercise? _phraseOf(Word word, {required int extra}) {
    if (!word.hasExample) {
      return null;
    }
    final parts = _analyzer.analyze(word.exampleChinese);
    if (!PhraseExercise.fits(parts)) {
      return null;
    }
    return PhraseExercise(
      example: _exampleOf(word),
      parts: parts,
      extra: _strangers(word, parts, extra),
      random: _random,
    );
  }

  List<PhraseTile> _strangers(Word word, List<SentencePart> parts, int count) {
    final near = _words.where((other) {
      return other.level == word.level &&
          other.hanzi.length < 4 &&
          !word.exampleChinese.contains(other.hanzi);
    }).toList();
    final chosen = <PhraseTile>[];
    while (chosen.length < count && near.isNotEmpty) {
      final other = near.removeAt(_random.nextInt(near.length));
      chosen.add(
        PhraseTile(text: other.hanzi, pinyin: other.pinyin, gloss: other.gloss),
      );
    }
    return chosen;
  }

  List<SpeakingExercise> speaking(int level) {
    final exercises = <SpeakingExercise>[];
    for (final word in _mixed(wordsUpTo(level), PracticeKind.speaking)) {
      final exercise = word.hasExample
          ? SpeakingExercise.of(_exampleOf(word))
          : null;
      if (exercise != null) {
        exercises.add(exercise);
      }
      if (exercises.length == lessonSize) {
        break;
      }
    }
    exercises.sort((left, right) {
      return left.phrase.signs.length.compareTo(right.phrase.signs.length);
    });
    return exercises;
  }

  List<GapExercise> gaps(int level) {
    final pool = wordsUpTo(level);
    final exercises = <GapExercise>[];
    for (final word in _mixed(pool, PracticeKind.gap)) {
      final exercise = _gapOf(word, pool);
      if (exercise != null) {
        exercises.add(exercise);
      }
      if (exercises.length == lessonSize) {
        break;
      }
    }
    return exercises;
  }

  GapExercise? _gapOf(Word word, List<Word> pool) {
    if (!word.hasExample) {
      return null;
    }
    return GapExercise.build(
      word: word,
      example: _exampleOf(word),
      pool: pool,
      random: _random,
    );
  }

  MockExam exam(int level) {
    final words = _words.where((word) {
      return word.level == level;
    }).toList();
    final mixed = List.of(words)..shuffle(_random);
    final queue = mixed.iterator;
    final questions = <ExamQuestion>[];
    for (final MapEntry(key: part, value: count) in MockExam.plan.entries) {
      var added = 0;
      while (added < count && queue.moveNext()) {
        final question = _question(part, queue.current, words);
        if (question != null) {
          questions.add(question);
          added += 1;
        }
      }
    }
    return MockExam(level: level, questions: questions);
  }

  ExamQuestion? _question(ExamPart part, Word word, List<Word> words) {
    switch (part) {
      case ExamPart.wordByEar:
      case ExamPart.reading:
        return MockExam.wordQuestion(
          part: part,
          word: word,
          pool: words,
          random: _random,
        );
      case ExamPart.phraseByEar:
        if (!word.hasExample) {
          return null;
        }
        final others = [
          for (final other in _sample(words, 40))
            if (other.hasExample) _exampleOf(other),
        ];
        return MockExam.phraseQuestion(
          example: _exampleOf(word),
          pool: others,
          random: _random,
        );
      case ExamPart.gap:
        final gap = _gapOf(word, words);
        if (gap == null) {
          return null;
        }
        return ExamQuestion.choice(
          part: part,
          options: [for (final option in gap.options) option.hanzi],
          answer: gap.options.indexOf(word),
          word: word,
          example: gap.example,
          gap: gap,
        );
      case ExamPart.order:
        final phrase = _phraseOf(word, extra: 0);
        return phrase == null ? null : ExamQuestion.order(phrase);
    }
  }

  List<Word> _sample(List<Word> words, int count) {
    final start = _random.nextInt(words.length);
    return [
      for (var step = 0; step < min(count, words.length); step += 1)
        words[(start + step * 7) % words.length],
    ];
  }

  List<Word> _mixed(List<Word> words, PracticeKind kind) {
    final log = _log();
    final places = {
      for (final word in words) word.id: _placeOf(word, log, kind),
    };
    final mixed = List.of(words);
    mixed.sort((left, right) {
      return places[left.id]!.compareTo(places[right.id]!);
    });
    return mixed;
  }

  double _placeOf(Word word, PracticeLog log, PracticeKind kind) {
    final isPassed = (log.about(kind, '${word.id}').share ?? 0) > 0.5;
    final weight =
        (_isStarted(word) ? _startedWeight : 1) *
        (isPassed ? _passedWeight : 1);
    return -_log1(_random.nextDouble()) / weight;
  }

  static double _log1(double value) {
    return log(max(value, 1e-12));
  }
}
