import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/calendar_day.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_session.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/word.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;

  setUp(() async {
    storage = await TestStorage.create();
    storage.controller.changeSettings((current) {
      return current.copyWith(lessonModes: const [StudyMode.meaning]);
    });
  });

  tearDown(() async {
    await storage.dispose();
  });

  void practise(PracticeKind kind, {String topic = '1', bool passed = true}) {
    storage.controller.recordPractice(kind, topic: topic, passed: passed);
  }

  void answerWord(Word word, List<bool> answers) {
    for (final passed in answers) {
      final session = StudySession(
        title: 'Слово',
        tasks: storage.controller.planFor([word]).tasks,
      );
      storage.controller.answer(session, passed: passed);
      storage.clock.advance(const Duration(seconds: 5));
    }
  }

  List<Word> learn(int count) {
    final words = storage.controller.levelList(1).words.take(count).toList();
    for (final word in words) {
      answerWord(word, [true, true]);
    }
    return words;
  }

  Set<String> earned() {
    return {
      for (final achievement in storage.controller.collectSeals())
        achievement.code,
    };
  }

  group('печати', () {
    test('выдаются один раз и остаются после перезапуска', () async {
      expect(earned(), isEmpty);
      learn(1);
      expect(earned(), {'word-1'});
      expect(earned(), isEmpty);
      learn(10);
      expect(earned(), {'word-10'});
      final moment = storage.controller.seals['word-10'];
      await storage.reopen();
      expect(storage.controller.seals.keys, {'word-1', 'word-10'});
      expect(
        storage.controller.seals['word-10']!.difference(moment!).inSeconds,
        0,
      );
      expect(earned(), isEmpty);
    });

    test('за практику, экзамен и найденный сюрприз тоже есть печати', () {
      for (var count = 0; count < 50; count += 1) {
        practise(PracticeKind.tonePair, topic: '23');
      }
      expect(earned(), {'pairs-50'});
      practise(PracticeKind.exam, topic: 'hsk1:56', passed: false);
      expect(earned(), isEmpty);
      practise(PracticeKind.exam, topic: 'hsk1:96');
      expect(earned(), {'exam-1', 'exam-95'});
      expect(storage.controller.bestExam(1), 96);
      expect(storage.controller.bestExam(2), 0);
      practise(PracticeKind.surprise, topic: 'head');
      expect(earned(), {'surprise'});
    });

    test('ошибочные ответы на печать не влияют', () {
      for (var count = 0; count < 60; count += 1) {
        practise(PracticeKind.gap, passed: false);
      }
      expect(earned(), isEmpty);
    });

    test('утренние и ночные ответы считаются по часам', () {
      final word = storage.controller.levelList(1).words.first;
      storage.clock.now = DateTime(2026, 12, 25, 23, 10);
      answerWord(word, List.filled(10, true));
      expect(earned(), {'word-1', 'night'});
      storage.clock.now = DateTime(2026, 12, 26, 6);
      answerWord(word, List.filled(10, true));
      expect(earned(), {'dawn'});
    });
  });

  group('серия дней', () {
    test('день с одной практикой тоже идёт в серию', () {
      learn(1);
      storage.clock.advance(const Duration(days: 1));
      practise(PracticeKind.phrase);
      storage.clock.advance(const Duration(days: 1));
      expect(storage.controller.streak, 2);
      learn(2);
      expect(storage.controller.streak, 3);
      expect(storage.controller.bestStreak, 3);
      storage.clock.advance(const Duration(days: 5));
      expect(storage.controller.streak, 0);
      expect(storage.controller.bestStreak, 3);
      expect(earned(), containsAll(['streak-3']));
    });

    test('ответы практики видны в делах за день', () {
      learn(1);
      practise(PracticeKind.hearing, passed: false);
      expect(storage.controller.answersOn(storage.controller.today), 3);
    });
  });

  group('трудные слова', () {
    test('слово с двумя ошибками попадает в трудные и уходит из них', () {
      final words = storage.controller.levelList(1).words;
      answerWord(words[0], [false, true]);
      answerWord(words[1], [false, false, true]);
      expect(storage.controller.hardWords(), [words[1]]);
      expect(storage.controller.hardPlan().words, [words[1]]);
      expect(storage.controller.mistakesIn(words[1]), 2);
      answerWord(words[1], [true, true, true]);
      expect(storage.controller.hardWords(), isEmpty);
      expect(storage.controller.hardPlan().isEmpty, isTrue);
    });

    test('фразы дня начинаются с недавних слов', () {
      final words = storage.controller.levelList(3).words.where((word) {
        return word.exampleChinese.length > 6;
      }).toList();
      answerWord(words[5], [true]);
      answerWord(words[9], [true]);
      final shown = storage.controller.phraseWords();
      expect(shown, hasLength(6));
      expect(shown.take(2), [words[9], words[5]]);
      expect(shown.toSet(), hasLength(6));
    });
  });

  group('план', () {
    test('видно, к какому дню закончится уровень', () {
      storage.controller.changeSettings((current) {
        return current.copyWith(dailyGoal: 10, targetLevel: 1);
      });
      final total = storage.controller.levelList(1).words.length;
      final days = (total / 10).ceil() - 1;
      final today = storage.controller.today;
      expect(storage.controller.finishDay, today.plusDays(days));
      storage.controller.changeSettings((current) {
        return current.copyWith(dailyGoal: 50);
      });
      expect(
        storage.controller.finishDay!.compareTo(today.plusDays(days)),
        lessThan(0),
      );
    });

    test('после всех слов уровня дня окончания больше нет', () {
      for (final word in storage.controller.levelList(1).words) {
        storage.controller.setKnown(word, known: true);
      }
      expect(storage.controller.finishDay, isNull);
      expect(storage.controller.isTargetLevelComplete, isTrue);
    });

    test('повторения на неделю вперёд складываются по дням', () {
      learn(3);
      final forecast = storage.controller.reviewForecast();
      expect(forecast, hasLength(7));
      expect(forecast.reduce((left, right) => left + right), 3);
      storage.clock.advance(const Duration(days: 30));
      expect(storage.controller.reviewForecast().first, 3);
    });
  });

  group('перенос и хранение', () {
    test('практика и печати переносятся файлом без повторов', () async {
      learn(1);
      practise(PracticeKind.exam, topic: 'hsk1:80');
      practise(PracticeKind.gap, passed: false);
      storage.controller.collectSeals();
      final file = storage.controller.exportProgress();
      final other = await TestStorage.create();
      addTearDown(other.dispose);
      for (var time = 0; time < 2; time += 1) {
        other.controller.importProgress(file);
        final log = other.controller.practiceLog;
        expect(log.of(PracticeKind.exam).answers, 1);
        expect(log.of(PracticeKind.gap).answers, 1);
        expect(log.of(PracticeKind.gap).passed, 0);
        expect(other.controller.bestExam(1), 80);
        expect(other.controller.seals.keys, {'word-1', 'exam-1'});
      }
      expect(other.controller.collectSeals(), isEmpty);
    });

    test('файл первой версии без практики и печатей читается', () {
      learn(2);
      final file = storage.controller.exportProgress();
      final old = jsonDecode(file) as Map<String, dynamic>
        ..remove('practice')
        ..remove('seals');
      storage.controller.resetProgress();
      expect(storage.controller.totalAnswers, 0);
      expect(storage.controller.importProgress(jsonEncode(old)), 4);
      expect(storage.controller.learnedHere(), 2);
    });

    test('сброс стирает ответы, практику и печати насовсем', () async {
      learn(1);
      practise(PracticeKind.phrase);
      storage.controller.collectSeals();
      storage.controller.resetProgress();
      for (var time = 0; time < 2; time += 1) {
        expect(storage.controller.totalAnswers, 0);
        expect(storage.controller.seals, isEmpty);
        expect(storage.controller.streak, 0);
        expect(storage.controller.practiceLog.days, isEmpty);
        await storage.reopen();
      }
    });

    test('база прошлой версии обновляется без потерь', () async {
      learn(3);
      final path = '${storage.folder.path}/progress.db';
      storage.storage.close();
      final database = sqlite3.open(path);
      database.execute('DROP TABLE practice');
      database.execute('DROP TABLE seals');
      database.execute('ALTER TABLE read_stories DROP COLUMN place');
      database.userVersion = 3;
      database.close();
      await storage.reopen();
      expect(storage.controller.learnedHere(), 3);
      practise(PracticeKind.phrase);
      storage.controller.collectSeals();
      await storage.reopen();
      final log = storage.controller.practiceLog;
      expect(log.of(PracticeKind.phrase).answers, 1);
      expect(log.days, {CalendarDay.of(storage.clock.now)});
      expect(storage.controller.seals.keys, {'word-1'});
    });

    test(
      'место в истории своё у каждой истории и переживает перезапуск',
      () async {
        final list = storage.controller.topicLists(1).first;
        final first = storage.controller.openStory(list);
        expect(storage.controller.placeInStory(list, first), 0);
        storage.controller.keepPlaceInStory(list, first, 4);
        storage.clock.advance(const Duration(minutes: 1));
        final second = storage.controller.writeStory(list, after: first);
        expect(storage.controller.placeInStory(list, second), 0);
        storage.controller.keepPlaceInStory(list, second, 2);

        await storage.reopen();
        final reopened = storage.controller.openStory(list);
        expect(reopened.code, second.code);
        expect(storage.controller.placeInStory(list, reopened), 2);
        expect(storage.controller.placeInStory(list, first), 4);

        storage.controller.keepPlaceInStory(list, reopened, 99);
        expect(storage.controller.placeInStory(list, reopened), 0);
      },
    );

    test('прочитанные истории прошлой версии остаются прочитанными', () async {
      final list = storage.controller.topicLists(1).first;
      final story = storage.controller.openStory(list);
      final path = '${storage.folder.path}/progress.db';
      storage.storage.close();
      final database = sqlite3.open(path);
      database.execute('ALTER TABLE read_stories DROP COLUMN place');
      database.userVersion = 4;
      database.close();
      await storage.reopen();
      expect(storage.controller.openStory(list).code, story.code);
      expect(storage.controller.placeInStory(list, story), 0);
      storage.controller.keepPlaceInStory(list, story, 3);
      expect(storage.controller.placeInStory(list, story), 3);
    });

    test('скорость речи и имя остаются после перезапуска', () async {
      storage.controller.changeSettings((current) {
        return current.copyWith(
          speechSpeed: SpeechSpeed.slow,
          movesScenes: false,
          chineseName: '小明',
        );
      });
      await storage.reopen();
      final settings = storage.controller.settings;
      expect(settings.speechSpeed, SpeechSpeed.slow);
      expect(settings.movesScenes, isFalse);
      expect(settings.chineseName, '小明');
    });
  });

  test('в уроке считаются верные ответы подряд и трудные слова', () {
    final words = storage.controller.levelList(1).words.take(4).toList();
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.planFor(words).tasks,
    );
    final first = session.current!.word;
    for (final passed in [true, true, true, false, true]) {
      storage.controller.answer(session, passed: passed);
    }
    expect(session.combo, 1);
    expect(session.bestCombo, 3);
    expect(session.mistakes, 1);
    expect(session.hardWords, hasLength(1));
    expect(session.hardWords, isNot(contains(first)));
    expect(session.easyWords, hasLength(3));
  });
}
