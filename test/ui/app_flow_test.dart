import 'package:shilao/app/opened_app.dart';
import 'package:shilao/domain/basics.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/shilao_app.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/lesson/writing_board.dart';
import 'package:shilao/ui/theme/app_icons.dart';
import 'package:shilao/ui/widgets/collection_look.dart';
import 'package:shilao/ui/widgets/laughing_face.dart';
import 'package:shilao/ui/widgets/sound_button.dart';
import 'package:shilao/ui/widgets/talking_head.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/handwriting.dart';
import '../support/test_services.dart';
import '../support/test_storage.dart';

class Launched {
  const Launched(this.storage, this.services);

  final TestStorage storage;
  final TestServices services;
}

Future<Launched> launch(
  WidgetTester tester, {
  Size size = const Size(1120, 760),
  AppTheme theme = AppTheme.mint,
  bool onboarded = true,
  List<StudyMode> modes = const [StudyMode.meaning],
  ScriptedCoach? coach,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  late TestStorage storage;
  await tester.runAsync(() async {
    storage = await TestStorage.create();
  });
  final services = TestServices(coach: coach);
  storage.controller.changeSettings((current) {
    return current.copyWith(
      theme: theme,
      onboarded: onboarded,
      lessonModes: modes,
    );
  });
  await tester.pumpWidget(
    ShilaoApp(
      app: OpenedApp(
        controller: storage.controller,
        services: services.services,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return Launched(storage, services);
}

Finder tip(String message) {
  return find.byWidgetPredicate((widget) {
    return widget is Tooltip && widget.message == message;
  });
}

Future<void> close(WidgetTester tester, Launched app) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(app.storage.dispose);
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, HomeTab tab) async {
  await tester.tap(find.text(tab.title).first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('выбор на первом экране сохраняется даже при быстрых нажатиях', (
    tester,
  ) async {
    final app = await launch(tester, onboarded: false);
    await tester.tap(find.text('HSK 2'));
    await tester.tap(find.text('Красно-чёрная'));
    await tester.tap(find.text('Начать учиться'));
    await tester.pumpAndSettle();
    final settings = app.storage.controller.settings;
    expect(settings.theme, AppTheme.daydoshi);
    expect(settings.knownLevel, 2);
    expect(settings.targetLevel, 3);
    expect(find.byType(HomeShell), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('урок проходится с клавиатуры и попадает в прогресс', (
    tester,
  ) async {
    final app = await launch(tester);
    final controller = app.storage.controller;
    final first = controller.todayPlan().words.first;
    await press(tester, find.text('Начать урок'));

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(app.services.speaker.played, ['assets/audio/words/${first.id}.m4a']);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(controller.totalAnswers, 1);
    expect(controller.totalPassed, 0);

    var presses = 0;
    while (find.text('Урок пройден').evaluate().isEmpty && presses < 40) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      presses += 1;
    }
    expect(find.text('Урок пройден'), findsOneWidget);
    expect(find.textContaining('С ошибками: 1'), findsOneWidget);
    expect(controller.learnedToday, 5);

    await press(tester, find.text('Готово'));
    expect(find.text('Цель на сегодня выполнена!'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('второе нажатие во время полёта карточки не считается ответом', (
    tester,
  ) async {
    final app = await launch(tester);
    await press(tester, find.text('Начать урок'));
    await tester.tap(tip('Знаю (2 или →)'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(app.storage.controller.totalAnswers, 1);
    await close(tester, app);
  });

  testWidgets('мышью открываются перевод, чтение и примеры', (tester) async {
    final app = await launch(tester);
    final controller = app.storage.controller;
    final first = controller.todayPlan().words.first;
    await press(tester, find.text('Начать урок'));
    final hint = tip('Подсказка (H)');
    await tester.tap(hint);
    await tester.pumpAndSettle();
    await tester.tap(hint);
    await tester.pumpAndSettle();
    expect(find.text(first.gloss).hitTestable(), findsOneWidget);
    expect(find.text(first.pinyin).hitTestable(), findsOneWidget);

    await tester.tap(tip('Примеры (E)'));
    await tester.pumpAndSettle();
    final example = controller.examplesFor(first).first;
    expect(find.text(example.translation), findsNothing);
    await tester.tap(hint);
    await tester.pumpAndSettle();
    expect(find.text(example.translation), findsOneWidget);
    await tester.tap(tip('Вернуться к слову (E)'));
    await tester.pumpAndSettle();

    await tester.tap(tip('Не учить это слово'));
    await tester.pumpAndSettle();
    expect(controller.masteredTotal, 1);
    expect(controller.totalAnswers, 0);
    await close(tester, app);
  });

  testWidgets('иероглиф пишется мышью: контур, потом по памяти', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.writing]);
    await tester.tap(find.text('Начать урок'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final hand = Handwriting(tester);
    expect(hand.exercise.isTracing, isTrue);

    await hand.writeStroke(reversed: true);
    expect(find.text('Эту черту ведут в другую сторону'), findsOneWidget);
    expect(hand.exercise.strokeIndex, 0);

    await hand.writeAll();
    expect(hand.exercise.isComplete, isTrue);
    expect(hand.exercise.isTracing, isFalse);
    expect(find.textContaining('Готово'), findsOneWidget);
    expect(app.services.speaker.played, hasLength(1));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.storage.controller.totalAnswers, 1);
    expect(app.storage.controller.totalPassed, 1);
    expect(find.byType(WritingBoard), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('следующий иероглиф можно писать сразу, не дожидаясь показа', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.writing]);
    await press(tester, find.text('Начать урок'));
    final hand = Handwriting(tester);
    final characters = hand.exercise.characters;
    for (var stage = 0; stage < 2; stage += 1) {
      for (final character in characters) {
        for (final median in character.medians) {
          await hand.draw(median, pause: const Duration(milliseconds: 20));
        }
      }
    }
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    expect(hand.exercise.isComplete, isTrue);
    expect(hand.exercise.mistakes, 0);
    await close(tester, app);
  });

  testWidgets('пример из урока копируется кнопкой и выделяется мышкой', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.meaning]);
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    final controller = app.storage.controller;
    final word = controller.todayPlan().tasks.first.word;
    final example = controller.examplesFor(word).first;
    await press(tester, find.text('Начать урок'));
    await tester.tap(tip('Скопировать слово'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionArea), findsNothing);
    await tester.tap(tip('Скопировать предложение').first);
    await tester.pump();
    expect(copied, [word.hanzi, example.chinese]);
    expect(tip('Скопировано'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(tip('Скопировано'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.byType(SelectionArea), findsWidgets);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
    await close(tester, app);
  });

  testWidgets('если скопировать не вышло, приложение об этом говорит', (
    tester,
  ) async {
    final app = await launch(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'copy_fail');
        }
        return null;
      },
    );
    await press(tester, find.text('Начать урок'));
    await tester.tap(tip('Скопировать слово'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Не получилось скопировать'), findsOneWidget);
    expect(tip('Скопировано'), findsNothing);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
    await close(tester, app);
  });

  testWidgets('слово можно написать мышкой прямо с карточки', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await press(tester, find.text('爸爸'));
    await press(tester, find.text('Написать'));
    final hand = Handwriting(tester);
    expect(hand.exercise.isTracing, isTrue);
    await hand.writeAll();
    expect(find.text('Готово, без ошибок'), findsOneWidget);
    expect(app.storage.controller.totalAnswers, 0);
    await press(tester, find.text('Заново'));
    expect(hand.exercise.strokeIndex, 0);
    await tester.tap(find.text('Подсказка'));
    await tester.pump();
    expect(hand.exercise.showsNextStroke, isTrue);
    await tester.tap(tip('Закрыть письмо'));
    await tester.pumpAndSettle();
    await close(tester, app);
  });

  testWidgets('тоны выбираются мышью, верный ответ засчитывается сам', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.tones]);
    final controller = app.storage.controller;
    final tasks = controller.todayPlan().tasks;
    await press(tester, find.text('Начать урок'));
    expect(find.text('Определи тоны'), findsOneWidget);
    expect(app.services.speaker.played, [
      'assets/audio/words/${tasks.first.word.id}.m4a',
    ]);
    for (final syllable in controller.tonesFor(tasks.first.word).syllables) {
      final button = RegExp('^Тон ${syllable.tone},');
      await tester.tap(find.bySemanticsLabel(button));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.textContaining('Верно!'), findsOneWidget);
    expect(controller.totalAnswers, 0);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(controller.totalPassed, 1);
    await close(tester, app);
  });

  testWidgets('после ошибки в тоне показан верный ответ, урок ждёт', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.tones]);
    final controller = app.storage.controller;
    final word = controller.todayPlan().tasks.first.word;
    await press(tester, find.text('Начать урок'));
    final syllables = controller.tonesFor(word).syllables;
    final wrong = syllables.first.tone == 4 ? 1 : 4;
    final key = wrong == 4
        ? LogicalKeyboardKey.digit4
        : LogicalKeyboardKey.digit1;
    for (var index = 0; index < syllables.length; index += 1) {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Правильно: '), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(controller.totalAnswers, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(controller.totalAnswers, 1);
    expect(controller.totalPassed, 0);

    await tester.tap(tip('Подсказка (H)'));
    await tester.pumpAndSettle();
    expect(find.text('Третий: вниз и вверх'), findsOneWidget);
    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();
    await close(tester, app);
  });

  testWidgets('оценка произношения показывает баллы и свою запись', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.pronunciation]);
    await press(tester, find.text('Начать урок'));
    await tester.tap(tip('Сказать слово'));
    await tester.pumpAndSettle();
    expect(find.text('Слушаю…'), findsOneWidget);
    await tester.tap(tip('Закончить запись'));
    await tester.pumpAndSettle();
    expect(find.text('Произношение'), findsOneWidget);
    expect(find.text('Тон'), findsOneWidget);
    expect(find.text('тон'), findsWidgets);
    expect(find.text('100'), findsWidgets);
    await tester.tap(find.text('Моя запись'));
    expect(app.services.speaker.played, contains('запись.wav'));
    await close(tester, app);
  });

  testWidgets('без доступа к микрофону объясняется, что делать', (
    tester,
  ) async {
    final app = await launch(
      tester,
      modes: [StudyMode.pronunciation],
      coach: ScriptedCoach(allowed: false),
    );
    await press(tester, find.text('Начать урок'));
    await tester.tap(tip('Сказать слово'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Нет доступа к микрофону'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('поиск показывает статью, а пустой запрос ничего не ломает', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), 'pingguo');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('苹果'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'щщщщ');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ничего не нашлось'), findsOneWidget);
    await tester.tap(tip('Очистить'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Найди любое слово'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('список из коллекции добавляется в избранное', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('В избранное'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await openTab(tester, HomeTab.learn);
    expect(find.text('Семья и люди'), findsOneWidget);
    await close(tester, app);
  });

  for (final theme in AppTheme.values) {
    testWidgets('коллекции открываются до истории: ${theme.name}', (
      tester,
    ) async {
      final app = await launch(
        tester,
        size: const Size(940, 600),
        theme: theme,
      );
      final controller = app.storage.controller;
      expect(controller.collections, hasLength(3));
      for (final collection in controller.collections) {
        await openTab(tester, HomeTab.library);
        await press(
          tester,
          find.bySemanticsLabel(RegExp('^${collection.title},')),
        );
        expect(find.byType(CollectionBanner), findsOneWidget);
        await press(tester, find.text(collection.sections.first.title));
        expect(find.textContaining('HSK 9'), findsNothing);
        await tester.tap(tip('История со словами списка'));
        await tester.pumpAndSettle();
        final text = controller.openStory(collection.sections.first);
        expect(find.text(text.sentences.first.chinese), findsOneWidget);
        for (var step = 0; step < 3; step += 1) {
          await tester.tap(tip('Назад'));
          await tester.pumpAndSettle();
        }
      }
      await close(tester, app);
    });
  }

  testWidgets('свой список создаётся, наполняется текстом и печатается', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel('Новый список'));
    await tester.enterText(find.byType(TextField).last, 'Море');
    await tester.pump();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Добавить слова'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      '海盗\n船长\nъъъ\n宝藏 bǎozàng сокровище',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Найдено: 3 слова'), findsOneWidget);
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
    expect(find.text('海盗'), findsOneWidget);
    expect(find.text('сокровище'), findsOneWidget);

    await tester.tap(tip('Сделать прописи в PDF'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('3').last);
      await tester.pump();
      for (var wait = 0; wait < 100; wait += 1) {
        if (app.services.files.saved.isNotEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(app.services.files.saved.single.name, 'Прописи — Море');
    expect(app.services.files.saved.single.bytes.length, greaterThan(1000));
    await close(tester, app);
  });

  testWidgets('у слова без знака тона подписан нейтральный тон', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), '吗');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('нейтральный тон'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '妈妈');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ma — нейтральный тон'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('слово из словаря добавляется в новый список', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), '海盗');
    await tester.pump(const Duration(milliseconds: 300));
    await press(tester, find.text('В список').first);
    await tester.tap(find.text('Создать новый список'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Пираты');
    await tester.pump();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();
    final list = app.storage.controller.ownLists.single;
    expect(list.title, 'Пираты');
    expect(list.words.single.hanzi, '海盗');
    await close(tester, app);
  });

  testWidgets('история показывает перевод, пиньинь и пробелы и звучит подряд', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('История со словами списка'));
    await tester.pumpAndSettle();
    expect(find.text('我家有五个人。'), findsOneWidget);
    expect(find.text('В моей семье пять человек.'), findsNothing);
    await tester.tap(find.text('Перевод'));
    await tester.tap(find.text('Пиньинь'));
    await tester.tap(find.text('Пробелы'));
    await tester.pumpAndSettle();
    expect(find.text('В моей семье пять человек.'), findsOneWidget);
    expect(find.text('我 家 有 五 个 人。'), findsOneWidget);
    expect(find.textContaining('Wǒ jiā yǒu wǔ gè rén.'), findsOneWidget);
    final list = app.storage.controller.topicLists(1).first;
    final text = app.storage.controller.texts.textsFor(list).first;
    await tester.tap(find.text('слушать подряд'));
    await tester.pumpAndSettle();
    expect(app.services.speaker.played, hasLength(text.sentences.length));
    final shown = <String>{text.code};
    for (var press = 0; press < 5; press += 1) {
      app.storage.clock.advance(const Duration(minutes: 1));
      await tester.tap(find.text('Новая история'));
      await tester.pumpAndSettle();
      shown.add(app.storage.controller.openStory(list).code);
    }
    expect(shown, hasLength(6));
    await close(tester, app);
  });

  testWidgets('предложение истории разбирается по словам', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('История со словами списка'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Разобрать предложение 2'));
    await tester.pumpAndSettle();
    expect(find.text('Грамматика'), findsOneWidget);
    expect(find.textContaining('Уточняет слово 爸爸'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Слово 我'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Уточняет слово 爸爸'), findsOneWidget);
    expect(find.text('Грамматика'), findsNothing);
    await tester.tap(tip('Вернуться к грамматике'));
    await tester.pumpAndSettle();
    expect(find.text('Грамматика'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('вставленный текст делится на предложения и объясняется', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.analysis);
    expect(tip('Назад'), findsNothing);
    await tester.enterText(
      find.byType(TextField),
      '1. 我把钥匙忘在家里了。\nЯ забыл ключи дома.\n2. 他比我大两岁。',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Я забыл ключи дома.'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Слово 钥匙'));
    await tester.pumpAndSettle();
    expect(find.text('прямое дополнение'), findsOneWidget);
    await tester.tap(find.text('他比我大两岁。'));
    await tester.pumpAndSettle();
    expect(app.services.translator.asked, ['他比我大两岁。']);
    expect(find.text('Перевод: 他比我大两岁。'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Слово 比'));
    await tester.pumpAndSettle();
    expect(find.text('Правило с этим словом'), findsOneWidget);
    expect(find.textContaining('кого сравнивают'), findsOneWidget);
    await openTab(tester, HomeTab.search);
    expect(find.textContaining('Разобрать'), findsNothing);
    await openTab(tester, HomeTab.analysis);
    expect(find.bySemanticsLabel('Слово 钥匙'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('без переводчика видны значения слов по порядку', (tester) async {
    final app = await launch(tester);
    final translator = app.services.translator;
    translator.finds = false;
    await openTab(tester, HomeTab.analysis);
    await tester.enterText(find.byType(TextField), '我喝茶。他喝水。');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(translator.asked, ['我喝茶。', '他喝水。']);
    expect(find.textContaining('чай'), findsWidgets);
    translator.works = false;
    await tester.enterText(find.byType(TextField), '你喝茶。他喝水。');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(translator.asked, hasLength(3));
    expect(find.textContaining('По словам: '), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('на карточке слова видно традиционное написание', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await press(tester, find.text('爸爸'));
    expect(find.textContaining('Традиционные'), findsNothing);
    await tester.tap(tip('Закрыть'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('妈妈'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await press(tester, find.text('妈妈'));
    expect(find.text('Традиционные: 媽媽'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('справочник открывает основы, грамматику и пиньинь', (
    tester,
  ) async {
    final app = await launch(tester);
    final speaker = app.services.speaker;
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^Основы,')));
    expect(find.text('Что мы учим'), findsOneWidget);
    for (final lesson in basicsLessons.skip(1)) {
      await press(tester, find.text(lesson.title).first);
    }
    await press(tester, find.bySemanticsLabel('Послушать 茶'));
    expect(speaker.played, hasLength(1));
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await press(tester, find.bySemanticsLabel(RegExp('^Грамматика,')));
    await tester.enterText(find.byType(TextField), '把');
    await tester.pumpAndSettle();
    await press(tester, find.text('把: что сделали с предметом'));
    await press(tester, find.byType(SoundButton).first);
    expect(speaker.played, hasLength(2));
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await press(tester, find.bySemanticsLabel(RegExp('^Пиньинь,')));
    await press(tester, find.bySemanticsLabel('bā, 八'));
    await press(tester, find.bySemanticsLabel('Начало zh'));
    await press(tester, find.bySemanticsLabel(RegExp('^zhōng, ')));
    expect(speaker.played, hasLength(4));
    await close(tester, app);
  });

  testWidgets('двадцать быстрых нажатий на звук вызывают говорящую голову', (
    tester,
  ) async {
    final app = await launch(tester);
    final speaker = app.services.speaker;
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('История со словами списка'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Разобрать предложение 2'));
    await tester.pumpAndSettle();
    final sound = find.byType(SoundButton).first;
    final place = tester.getCenter(sound);
    for (var count = 1; count < 20; count += 1) {
      await tester.tapAt(place);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(TalkingHead), findsNothing);
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect(find.byType(TalkingHead), findsOneWidget);
    expect(speaker.played, hasLength(20));
    expect(speaker.played.toSet(), hasLength(1));

    LaughingFace face() {
      return tester.widget<LaughingFace>(find.byType(LaughingFace));
    }

    final smile = face().mouth;
    speaker.sound(speaker.played.last);
    final mouths = <double>{};
    for (var frame = 0; frame < 12; frame += 1) {
      await tester.pump(const Duration(milliseconds: 40));
      mouths.add(face().mouth);
    }
    expect(mouths.length, greaterThan(6));
    speaker.sound(null);
    await tester.pumpAndSettle();
    expect(face().mouth, smile);

    await tester.tap(find.byType(LaughingFace));
    await tester.pump();
    expect(speaker.played, hasLength(21));

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.byType(TalkingHead), findsNothing);
    await close(tester, app);
  });

  testWidgets('прогресс сохраняется в файл, сбрасывается и возвращается', (
    tester,
  ) async {
    final app = await launch(tester);
    final controller = app.storage.controller;
    controller.setKnown(controller.levelList(1).words.first, known: true);
    await openTab(tester, HomeTab.settings);
    await press(tester, find.text('Сохранить в файл'));
    app.services.files.nextText = app.services.files.lastText;
    expect(app.services.files.saved.single.name, 'Shilao 2026-12-24');

    await press(tester, find.text('Сбросить мой прогресс'));
    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();
    expect(controller.masteredTotal, 0);

    await press(tester, find.text('Загрузить из файла'));
    expect(controller.masteredTotal, 1);

    app.services.files.nextText = 'не тот файл';
    await press(tester, find.text('Загрузить из файла'));
    expect(controller.masteredTotal, 1);
    expect(find.byType(SnackBar), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('последний вид заданий выключить нельзя', (tester) async {
    final app = await launch(
      tester,
      modes: [StudyMode.meaning, StudyMode.writing],
    );
    await tester.tap(tip('Что входит в урок'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).at(2));
    await tester.pumpAndSettle();
    expect(app.storage.controller.settings.lessonModes, [StudyMode.writing]);
    await close(tester, app);
  });

  for (final theme in AppTheme.values) {
    testWidgets('в самом маленьком окне всё помещается: ${theme.name}', (
      tester,
    ) async {
      final app = await launch(
        tester,
        size: const Size(940, 600),
        theme: theme,
      );
      app.storage.controller.changeSettings((current) {
        return current.copyWith(pinyinSize: PinyinSize.large);
      });
      for (final tab in HomeTab.values) {
        await openTab(tester, tab);
        if (tab == HomeTab.analysis) {
          await tester.enterText(
            find.byType(TextField),
            '虽然今天下雨，但是我们还是决定坐地铁去图书馆学习。',
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          expect(find.text('Грамматика'), findsOneWidget);
          await tester.tap(find.bySemanticsLabel('Слово 图书馆'));
          await tester.pumpAndSettle();
          expect(tip('Вернуться к грамматике'), findsOneWidget);
        }
        if (tab == HomeTab.progress) {
          await tester.tap(find.text('статистика'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('HSK 3.0'));
          await tester.pumpAndSettle();
        }
      }
      await press(tester, find.text('Памятка по тонам'));
      await press(tester, find.text('Понятно'));
      await openTab(tester, HomeTab.learn);
      await press(tester, tip('Что входит в урок'));
      await press(tester, find.text('Готово'));
      await press(tester, tip('Клавиши в уроке'));
      await press(tester, find.text('Понятно'));
      for (final mode in StudyMode.values) {
        app.storage.controller.changeSettings((current) {
          return current.copyWith(lessonModes: [mode]);
        });
        await tester.pumpAndSettle();
        await tester.tap(find.text('Начать урок'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(tip('Примеры (E)'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.byIcon(AppIcons.arrowLeft));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }
      await close(tester, app);
    });
  }
}
