import 'package:shilao/domain/progress_backup.dart';
import 'package:shilao/domain/progress_book.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_session.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/word.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

const List<StudyMode> meaningOnly = [StudyMode.meaning];

void main() {
  late TestStorage storage;

  setUp(() async {
    storage = await TestStorage.create();
  });

  tearDown(() async {
    await storage.dispose();
  });

  void change(StudySettings Function(StudySettings current) change) {
    storage.controller.changeSettings(change);
  }

  void studyOnlyMeaning() {
    change((current) {
      return current.copyWith(lessonModes: meaningOnly);
    });
  }

  StudySession finishToday() {
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.todayPlan().tasks,
    );
    while (!session.isComplete) {
      storage.controller.answer(session, passed: true);
      storage.clock.advance(const Duration(seconds: 5));
    }
    return session;
  }

  test('урок на день даёт столько новых слов, сколько указано в цели', () {
    final controller = storage.controller;
    change((current) {
      return current.copyWith(dailyGoal: 7);
    });
    expect(controller.todayPlan().newWords, hasLength(7));
    final session = finishToday();
    expect(session.finished, 28);
    expect(session.finishedWords, 7);
    expect(controller.learnedToday, 7);
    expect(controller.todayPlan().isEmpty, isTrue);
    expect(controller.extraPlan().newWords, hasLength(7));
  });

  test('в уроке чередуются чтение, тоны, написание и произношение', () {
    final tasks = storage.controller.todayPlan().tasks;
    expect(tasks, hasLength(20));
    expect(tasks.map((task) => task.mode).toSet(), StudyMode.values.toSet());
    expect(tasks[0].mode, isNot(tasks[1].mode));
    expect(tasks.toSet(), hasLength(20));
  });

  test('выключенный вид заданий не попадает в урок', () {
    change((current) {
      return current.toggleLessonMode(StudyMode.pronunciation);
    });
    final modes = {
      for (final task in storage.controller.todayPlan().tasks) task.mode,
    };
    expect(modes, {StudyMode.meaning, StudyMode.tones, StudyMode.writing});
  });

  test('тоны появляются у тех, кто настраивал урок раньше', () {
    final old = StudySettings.fromMap(const {
      'lesson_modes': 'meaning,pronunciation',
    });
    expect(old.lessonModes, [
      StudyMode.meaning,
      StudyMode.tones,
      StudyMode.pronunciation,
    ]);
    final withoutTones = old.toggleLessonMode(StudyMode.tones);
    expect(StudySettings.fromMap(withoutTones.toMap()).lessonModes, [
      StudyMode.meaning,
      StudyMode.pronunciation,
    ]);
  });

  test('прогресс, настройки и избранное остаются после перезапуска', () async {
    final list = storage.controller.topicLists(2).first;
    storage.controller.toggleFavourite(list);
    change((current) {
      return current.copyWith(
        dailyGoal: 3,
        targetLevel: 2,
        hanziFont: HanziFont.printed,
        strokeRule: StrokeRule.lenient,
      );
    });
    finishToday();
    await storage.reopen();
    expect(storage.controller.learnedToday, 3);
    expect(storage.controller.settings.dailyGoal, 3);
    expect(storage.controller.settings.targetLevel, 2);
    expect(storage.controller.settings.hanziFont, HanziFont.printed);
    expect(storage.controller.settings.strokeRule, StrokeRule.lenient);
    expect(storage.controller.favouriteLists.single.id, list.id);
    expect(storage.controller.masteredIn(list), 3);
  });

  test('прерванный урок продолжается с начатых слов', () async {
    studyOnlyMeaning();
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.todayPlan().tasks,
    );
    final started = session.current!;
    storage.controller.answer(session, passed: true);
    await storage.reopen();
    final plan = storage.controller.todayPlan();
    expect(plan.studies.first, started);
    expect(plan.newWords, hasLength(5));
  });

  test('слова пройденных уровней не попадают в урок', () {
    final controller = storage.controller;
    change((current) {
      return current.copyWith(knownLevel: 1, targetLevel: 2);
    });
    expect(controller.isTargetLevelComplete, isFalse);
    expect(controller.levelProgress(1).mastered, 389);
    expect(controller.todayPlan().newWords.map((word) => word.level).toSet(), {
      2,
    });

    final word = controller.levelList(1).words.first;
    controller.setKnown(word, known: false);
    expect(controller.statusOf(word), WordStatus.fresh);
    expect(controller.todayPlan().newWords.first.id, word.id);
  });

  test('выученные слова возвращаются на повторение в свой день', () {
    finishToday();
    expect(storage.controller.todayPlan().repeats, isEmpty);
    storage.clock.advance(const Duration(days: 30));
    expect(storage.controller.todayPlan().repeatWords, hasLength(5));
    expect(storage.controller.todayPlan().repeats, hasLength(20));
  });

  test('слово, отмеченное известным, уходит из урока', () {
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.todayPlan().tasks,
    );
    final word = session.current!.word;
    storage.controller.markCurrentKnown(session);
    expect(session.finished, 4);
    expect(storage.controller.statusOf(word), WordStatus.known);
    expect(storage.controller.learnedToday, 0);
  });

  test('сброс списка забывает только его слова', () {
    final controller = storage.controller;
    final first = controller.topicLists(1).first;
    final other = controller.levelList(2);
    controller.setKnown(first.words.first, known: true);
    controller.setKnown(other.words.first, known: true);
    controller.resetList(first);
    expect(controller.masteredIn(first), 0);
    expect(controller.masteredIn(other), 1);
    controller.resetProgress();
    expect(controller.masteredTotal, 0);
  });

  test('свой список хранит слова HSK, словаря и свои переводы', () async {
    final controller = storage.controller;
    var list = controller.createList('Море');
    final result = controller.readWords(
      '海盗\n朋友\n海盗船 hǎidàochuán мой корабль\n䶮䶮䶮',
    );
    expect(result.unknown, ['䶮䶮䶮']);
    controller.addToList(list, result.words);
    controller.addToList(list, result.words);
    await storage.reopen();
    list = storage.controller.ownLists.single;
    expect(list.title, 'Море');
    expect([for (final word in list.words) word.hanzi], ['海盗', '朋友', '海盗船']);
    expect(list.words[0].isOwn, isTrue);
    expect(list.words[0].gloss, matches('[а-я]'));
    expect(list.words[1].level, greaterThan(0));
    expect(list.words[2].gloss, 'мой корабль');
    expect(storage.controller.favouriteLists.single.id, list.id);
    expect(storage.controller.todayPlan().newWords.first.hanzi, '海盗');

    storage.controller.removeFromList(list, list.words[0]);
    storage.controller.renameList(list, 'Океан');
    expect(storage.controller.ownLists.single.title, 'Океан');
    expect(storage.controller.ownLists.single.words, hasLength(2));
    storage.controller.deleteList(storage.controller.ownLists.single);
    expect(storage.controller.ownLists, isEmpty);
    expect(storage.controller.favouriteLists, isEmpty);
  });

  test('слова из чужих карточек находят своё место в словаре', () {
    final result = storage.controller.readWords(
      '愛[爱]\tai4\tverb love\n'
      '长\tzhǎng\tрасти\n'
      '长\tcháng\tдлинный\n'
      '海盜\thai3dao4\tpirate\n'
      '黑客松\thei1ke4song1\tхакатон\n'
      '我爱喝茶\tlove tea\n'
      '爱\tлюбовь\n'
      '䶮䶮䶮\tHSK 9\n'
      '䶮䶮\n',
    );
    final words = result.words;
    expect(
      [for (final word in words) word.hanzi],
      ['爱', '长', '长', '海盗', '黑客松', '我爱喝茶', '䶮䶮䶮'],
    );
    expect(words[0].isOwn, isFalse);
    expect(words[0].gloss, matches('[а-я]'));
    expect([words[1].pinyin, words[2].pinyin], ['zhǎng', 'cháng']);
    expect(words[1].isOwn || words[2].isOwn, isFalse);
    expect(words[3].traditional, '海盜');
    expect(words[3].gloss, matches('[а-я]'));
    expect(words[4].pinyin, 'hēikèsōng');
    expect(words[4].gloss, 'хакатон');
    expect(words[5].pinyin, 'wǒ ài hē chá');
    expect(words[5].gloss, 'love tea');
    expect(result.unknown, ['䶮䶮']);
  });

  test('прогресс переносится файлом и складывается без повторов', () async {
    final controller = storage.controller;
    change((current) {
      return current.copyWith(dailyGoal: 4, theme: AppTheme.daydoshi);
    });
    final list = controller.createList('Море');
    controller.addToList(list, controller.readWords('海盗').words);
    finishToday();
    final file = controller.exportProgress();

    final other = await TestStorage.create();
    addTearDown(other.dispose);
    final answers = other.controller.importProgress(file);
    expect(answers, controller.totalAnswers);
    expect(other.controller.learnedToday, controller.learnedToday);
    expect(other.controller.settings.theme, AppTheme.daydoshi);
    expect(other.controller.ownLists.single.words.single.hanzi, '海盗');
    expect(other.controller.importProgress(file), 0);

    final word = other.controller.levelList(4).words.first;
    other.controller.setKnown(word, known: true);
    other.controller.changeSettings((current) {
      return current.copyWith(dailyGoal: 9);
    });
    controller.importProgress(other.controller.exportProgress());
    expect(controller.statusOf(word), WordStatus.known);
    expect(controller.settings.dailyGoal, 4);
  });

  test('чужой или испорченный файл не портит прогресс', () {
    finishToday();
    final before = storage.controller.totalAnswers;
    for (final text in ['', '{}', '{"format":"daydoshi-progress"}', '[1]']) {
      expect(() {
        storage.controller.importProgress(text);
      }, throwsA(isA<BackupException>()));
    }
    const broken =
        '{"format":"daydoshi-progress","version":1,"events":[{"id":5}]}';
    expect(() {
      storage.controller.importProgress(broken);
    }, throwsA(isA<BackupException>()));
    expect(storage.controller.totalAnswers, before);
  });

  test('к слову подбираются примеры, где оно стоит отдельно', () {
    final controller = storage.controller;
    final word = controller.studyWordsFor('很').first;
    final examples = controller.examplesFor(word);
    expect(examples.length, inInclusiveRange(2, 4));
    for (final example in examples) {
      expect(example.parts, contains('很'));
      expect(example.parts.join(), example.chinese);
      expect(example.translation, matches('[а-яё]'));
    }
  });

  test('слово без черт не попадает в тренировку написания', () {
    const word = Word(
      id: 5000000,
      hanzi: '䶮',
      traditional: '䶮',
      pinyin: 'yǎn',
      level: Word.ownLevel,
      gloss: 'имя',
    );
    expect(storage.controller.supports(word, StudyMode.writing), isFalse);
    expect(storage.controller.supports(word, StudyMode.meaning), isTrue);
  });
}
