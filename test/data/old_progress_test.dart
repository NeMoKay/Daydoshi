import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/study_controller.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/word.dart';
import 'package:shilao/ui/home_shell.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';
import '../support/test_storage.dart';

const String folder = 'test/support/progress-1.0.0';
const String oldStrokeRule = 'stroke_rule';

void main() {
  setUpAll(loadAppFonts);

  final saved = jsonDecode(
    File('$folder/summary.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final moment = DateTime.parse(saved['now'] as String);

  Map<int, Word> wordsOf(StudyController controller) {
    return {
      for (var level = 1; level <= 5; level += 1)
        for (final word in controller.levelList(level).words) word.id: word,
      for (final list in controller.ownLists)
        for (final word in list.words) word.id: word,
    };
  }

  void expectSaved(StudyController controller) {
    final settings = controller.settings.toMap();
    final before = Map.of(saved['settings'] as Map<String, dynamic>);
    expect(before.remove(oldStrokeRule), StrokeRule.strict.name);
    expect(controller.settings.strokeRule, StrokeRule.lenient);
    for (final MapEntry(:key, :value) in before.entries) {
      expect(settings[key], value, reason: 'настройка $key');
    }
    expect(controller.totalAnswers, saved['answers']);
    expect(controller.totalPassed, saved['passed']);
    expect(controller.streak, saved['streak']);
    expect(controller.learnedToday, saved['learnedToday']);
    expect([
      for (final list in controller.favouriteLists) list.id,
    ], unorderedEquals(saved['favourites'] as List<dynamic>));
    expect({
      for (final list in controller.ownLists)
        list.title: [
          for (final word in list.words)
            '${word.id} ${word.hanzi} ${word.pinyin} ${word.gloss}',
        ],
    }, saved['ownLists']);
    final words = wordsOf(controller);
    for (final MapEntry(:key, :value)
        in (saved['statuses'] as Map<String, dynamic>).entries) {
      final word = words[int.parse(key)];
      expect(word, isNotNull, reason: 'слово $key');
      expect(
        [
          for (final mode in StudyMode.values)
            controller.statusOf(word!, mode).name,
        ],
        value,
        reason: word!.hanzi,
      );
    }
  }

  Future<TestStorage> openOld() {
    return TestStorage.create(
      now: moment,
      progress: File('$folder/progress.db'),
    );
  }

  test('прогресс из версии 1.0.0 открывается без потерь', () async {
    final storage = await openOld();
    expectSaved(storage.controller);
    final list = storage.controller.findList(saved['storyList'] as String)!;
    expect(storage.controller.openStory(list).code, saved['story']);
    await storage.reopen();
    expectSaved(storage.controller);
    await storage.dispose();
  });

  test('файл, сохранённый в версии 1.0.0, загружается', () async {
    final storage = await TestStorage.create(now: moment);
    final count = storage.controller.importProgress(
      File('$folder/export.json').readAsStringSync(),
    );
    expect(count, saved['answers']);
    expectSaved(storage.controller);
    await storage.dispose();
  });

  testWidgets('с прогрессом из версии 1.0.0 открываются все вкладки', (
    tester,
  ) async {
    late TestStorage storage;
    await tester.runAsync(() async {
      storage = await openOld();
    });
    final app = await launch(tester, opened: storage);
    for (final tab in HomeTab.values) {
      await openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab.title);
    }
    await openTab(tester, HomeTab.learn);
    await press(tester, find.text('Начать урок'));
    expect(tip('Закончить урок'), findsOneWidget);
    expectSaved(app.storage.controller);
    await close(tester, app);
  });
}
