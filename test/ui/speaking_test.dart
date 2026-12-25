import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/syllable.dart';
import 'package:shilao/domain/word.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/speaking/phrase_card.dart';
import 'package:shilao/ui/widgets/example_card.dart';
import 'package:shilao/ui/widgets/word_details.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';
import '../support/test_services.dart';

void main() {
  setUpAll(loadAppFonts);

  PracticeCount spoken(Launched app) {
    return app.storage.controller.practiceLog.of(PracticeKind.speaking);
  }

  List<Syllable?> withoutFirst(List<Syllable> expected) {
    return [null, null, ...expected.skip(2)];
  }

  Future<void> say(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('Слушаю…'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'фраза получает оценку, ошибки названы, попытку можно повторить',
    (tester) async {
      var clean = false;
      final app = await launch(
        tester,
        coach: ScriptedCoach(
          hear: (expected) {
            return clean ? expected : withoutFirst(expected);
          },
        ),
      );
      await openTab(tester, HomeTab.practice);
      await press(tester, find.text('Скажи фразу').first);
      expect(find.byType(PhraseCard), findsOneWidget);
      expect(find.text('Пропустить'), findsOneWidget);

      await say(tester);
      expect(find.text('нет'), findsNWidgets(2));
      expect(find.textContaining('слог пропущен'), findsNWidgets(2));
      expect(spoken(app).answers, 0);
      await tester.tap(find.text('Моя запись'));
      expect(app.services.speaker.played.last, 'запись.wav');
      await tester.tap(find.text('Образец'));
      expect(app.services.speaker.played.last, contains('assets/audio/'));

      clean = true;
      await say(tester);
      expect(find.text('Все звуки и тоны на месте.'), findsOneWidget);
      expect(spoken(app).answers, 1);
      expect(spoken(app).passed, 1);
      await say(tester);
      expect(spoken(app).answers, 1);

      clean = false;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Нажми и прочитай вслух'), findsOneWidget);
      await say(tester);
      for (var step = 0; step < 7; step += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
      expect(find.text('Верно: 1 из 8.'), findsOneWidget);
      expect(spoken(app).answers, 2);
      expect(spoken(app).passed, 1);
      await close(tester, app);
    },
  );

  testWidgets('пример слова можно сказать вслух прямо из окна слова', (
    tester,
  ) async {
    final app = await launch(tester);
    final word = app.storage.controller.topicLists(1).first.words.first;
    showWordDialog(tester.element(find.text('Начать урок')), word);
    await tester.pumpAndSettle();
    await press(
      tester,
      find.descendant(
        of: find.byType(ExampleCard).first,
        matching: tip('Сказать фразу'),
      ),
    );
    expect(find.text('Скажи фразу'), findsOneWidget);
    await say(tester);
    expect(find.text('Все звуки и тоны на месте.'), findsOneWidget);
    await say(tester);
    expect(spoken(app).answers, 1);
    await tester.tap(tip('Закрыть').last);
    await tester.pumpAndSettle();
    expect(find.text('Скажи фразу'), findsNothing);
    await close(tester, app);
  });

  testWidgets('само слово тоже можно сказать вслух из его окна', (
    tester,
  ) async {
    final app = await launch(tester);
    final word = app.storage.controller.topicLists(1).first.words.first;
    showWordDialog(tester.element(find.text('Начать урок')), word);
    await tester.pumpAndSettle();
    await press(tester, find.text('Сказать'));
    expect(find.text('Скажи слово'), findsOneWidget);
    await say(tester);
    expect(find.text('Все звуки и тоны на месте.'), findsOneWidget);
    expect(spoken(app).answers, 0);
    await tester.tap(find.text('Образец'));
    expect(
      app.services.speaker.played.last,
      'assets/audio/words/${word.id}.m4a',
    );
    await close(tester, app);
  });

  group('в карточке урока голос по желанию:', () {
    final voice = tip('Сказать вслух (V)');
    final stop = tip('Закончить запись (V)');
    final back = tip('Вернуться к слову (V)');

    Word current(Launched app) {
      return app.storage.controller.todayPlan().tasks.first.word;
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('слово проверяется, а ответ остаётся за человеком', (
      tester,
    ) async {
      final app = await launch(
        tester,
        coach: ScriptedCoach(
          hear: (expected) {
            return [
              for (final syllable in expected)
                syllable.copyWith(tone: syllable.tone % 4 + 1),
            ];
          },
        ),
      );
      final word = current(app);
      await press(tester, find.text('Начать урок'));
      await press(tester, voice);
      expect(find.text('Слушаю…'), findsOneWidget);
      await press(tester, stop);
      expect(find.text('Произношение'), findsOneWidget);
      expect(find.text('слышно'), findsWidgets);
      expect(find.text('Моя запись'), findsOneWidget);
      expect(app.storage.controller.totalAnswers, 0);

      await press(tester, back);
      expect(find.text('Произношение'), findsNothing);
      expect(find.text(word.gloss), findsOneWidget);
      await press(tester, tip('Знаю (2 или →)'));
      expect(app.storage.controller.totalPassed, 1);
      expect(find.text('Слушаю…'), findsNothing);
      expect(voice, findsOneWidget);
      await close(tester, app);
    });

    testWidgets('хватает клавиатуры, нажатие на карточку кончает запись', (
      tester,
    ) async {
      final app = await launch(tester);
      await press(tester, find.text('Начать урок'));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(find.text('Слушаю…'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('100'), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(find.text('100'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(app.storage.controller.totalPassed, 1);
      expect(find.text('Слушаю…'), findsNothing);
      await close(tester, app);
    });

    testWidgets('до ответа о тонах он молчит, после ответа урок ждёт', (
      tester,
    ) async {
      final app = await launch(tester, modes: [StudyMode.tones]);
      final controller = app.storage.controller;
      final word = current(app);
      await press(tester, find.text('Начать урок'));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(find.text('Слушаю…'), findsNothing);
      for (final syllable in controller.tonesFor(word).syllables) {
        await tester.tap(
          find.bySemanticsLabel(RegExp('^Тон ${syllable.tone},')),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.textContaining('Верно!'), findsOneWidget);
      await tester.tap(voice);
      await settle(tester);
      expect(find.text('Слушаю…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(controller.totalAnswers, 0);
      await tester.tap(stop);
      await settle(tester);
      expect(find.text('Произношение'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(controller.totalPassed, 1);
      await close(tester, app);
    });

    testWidgets('примеры прерывают запись, оценка дожидается возвращения', (
      tester,
    ) async {
      final app = await launch(tester);
      await press(tester, find.text('Начать урок'));
      await press(tester, voice);
      await press(tester, tip('Примеры (E)'));
      await press(tester, tip('Вернуться к слову (E)'));
      expect(find.text('Слушаю…'), findsNothing);
      expect(find.text('Нажми и скажи слово'), findsOneWidget);
      await press(tester, tip('Сказать слово'));
      await press(tester, tip('Закончить запись'));
      await press(tester, tip('Примеры (E)'));
      await press(tester, tip('Вернуться к слову (E)'));
      expect(find.text('Произношение'), findsOneWidget);
      await close(tester, app);
    });

    testWidgets('в задании на произношение вторая кнопка не нужна', (
      tester,
    ) async {
      final app = await launch(tester, modes: [StudyMode.pronunciation]);
      await press(tester, find.text('Начать урок'));
      expect(voice, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pumpAndSettle();
      expect(find.text('Слушаю…'), findsOneWidget);
      await close(tester, app);
    });

    testWidgets('поломка проверки не оставляет вечное ожидание', (
      tester,
    ) async {
      final app = await launch(tester, coach: BrokenCoach());
      await press(tester, find.text('Начать урок'));
      await press(tester, voice);
      await press(tester, stop);
      expect(find.text('Проверяю…'), findsNothing);
      expect(
        find.text('Не получилось проверить. Попробуй ещё раз.'),
        findsOneWidget,
      );
      await press(tester, tip('Знаю (2 или →)'));
      expect(app.storage.controller.totalPassed, 1);
      await close(tester, app);
    });
  });

  testWidgets('любое вставленное предложение можно сказать вслух', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.analysis);
    expect(find.text('Сказать вслух'), findsNothing);
    await tester.enterText(find.byType(TextField), '今天下雨，我们不去公园。');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await press(tester, find.text('Сказать вслух'));
    expect(find.byType(PhraseCard), findsOneWidget);
    await say(tester);
    expect(find.text('Моя запись'), findsOneWidget);
    expect(find.text('Образец'), findsNothing);
    await close(tester, app);
  });

  testWidgets('уход со страницы посреди записи ничего не ломает', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.practice);
    await press(tester, find.text('Скажи фразу').first);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('2/8'), findsOneWidget);
    expect(find.text('Нажми и прочитай вслух'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(PhraseCard), findsNothing);
    expect(spoken(app).answers, 0);
    await close(tester, app);
  });
}
