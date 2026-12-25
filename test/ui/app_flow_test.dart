import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/theme/app_icons.dart';
import 'package:shilao/ui/widgets/laughing_face.dart';
import 'package:shilao/ui/widgets/sound_button.dart';
import 'package:shilao/ui/widgets/talking_head.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';
import '../support/test_services.dart';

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

  for (final size in const [Size(940, 600), Size(1008, 640), Size(1144, 661)]) {
    testWidgets('первый экран целиком виден в окне $size', (tester) async {
      final app = await launch(tester, size: size, onboarded: false);
      final sheet = tester.state<ScrollableState>(
        find.ancestor(
          of: find.text('Оформление'),
          matching: find.byType(Scrollable),
        ),
      );
      expect(sheet.position.maxScrollExtent, 0);
      await tester.tap(find.text('Красно-чёрная'));
      await tester.tap(find.text('Начать учиться'));
      await tester.pumpAndSettle();
      expect(app.storage.controller.settings.theme, AppTheme.daydoshi);
      expect(find.text('Начать урок').hitTestable(), findsOneWidget);
      await close(tester, app);
    });
  }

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
