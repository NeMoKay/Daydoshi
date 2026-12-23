import 'package:daydoshi/domain/progress_book.dart';
import 'package:daydoshi/domain/study_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;

  setUp(() async {
    storage = await TestStorage.create();
  });

  tearDown(() async {
    await storage.dispose();
  });

  StudySession finishToday() {
    final session = StudySession(
      title: 'Урок',
      words: storage.controller.todayPlan().allWords,
    );
    while (!session.isComplete) {
      storage.controller.answer(session, passed: true);
      storage.clock.advance(const Duration(seconds: 5));
    }
    return session;
  }

  test('урок на день даёт столько новых слов, сколько указано в цели', () {
    final controller = storage.controller;
    controller.changeSettings((current) {
      return current.copyWith(dailyGoal: 7);
    });
    expect(controller.todayPlan().fresh, hasLength(7));
    final session = finishToday();
    expect(session.finished, 7);
    expect(controller.learnedToday, 7);
    expect(controller.todayPlan().isEmpty, isTrue);
    expect(controller.extraPlan().fresh, hasLength(7));
  });

  test('прогресс, настройки и избранное остаются после перезапуска', () async {
    final list = storage.controller.topicLists(2).first;
    storage.controller.toggleFavourite(list);
    storage.controller.changeSettings((current) {
      return current.copyWith(dailyGoal: 3, targetLevel: 2);
    });
    finishToday();
    await storage.reopen();
    expect(storage.controller.learnedToday, 3);
    expect(storage.controller.settings.dailyGoal, 3);
    expect(storage.controller.settings.targetLevel, 2);
    expect(storage.controller.favouriteLists.single.id, list.id);
    expect(storage.controller.masteredIn(list), 3);
  });

  test('прерванный урок продолжается с начатых слов', () async {
    final session = StudySession(
      title: 'Урок',
      words: storage.controller.todayPlan().allWords,
    );
    final started = session.current!;
    storage.controller.answer(session, passed: true);
    await storage.reopen();
    final plan = storage.controller.todayPlan();
    expect(plan.unfinished.single.id, started.id);
    expect(plan.newWords, hasLength(5));
  });

  test('слова пройденных уровней не попадают в урок', () {
    final controller = storage.controller;
    controller.changeSettings((current) {
      return current.copyWith(knownLevel: 1, targetLevel: 2);
    });
    expect(controller.isTargetLevelComplete, isFalse);
    expect(controller.levelProgress(1).mastered, 300);
    expect(controller.todayPlan().fresh.map((word) => word.level).toSet(), {2});

    final word = controller.levelList(1).words.first;
    controller.setKnown(word, known: false);
    expect(controller.statusOf(word), WordStatus.fresh);
    expect(controller.todayPlan().fresh.first.id, word.id);
  });

  test('выученные слова возвращаются на повторение в свой день', () {
    finishToday();
    expect(storage.controller.todayPlan().repeats, isEmpty);
    storage.clock.advance(const Duration(days: 30));
    expect(storage.controller.todayPlan().repeats, hasLength(5));
  });

  test('слово, отмеченное известным, уходит из урока', () {
    final session = StudySession(
      title: 'Урок',
      words: storage.controller.todayPlan().allWords,
    );
    final word = session.current!;
    storage.controller.markCurrentKnown(session);
    expect(session.finished, 1);
    expect(storage.controller.statusOf(word), WordStatus.known);
    expect(storage.controller.learnedToday, 0);
  });
}
