import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/syllable.dart';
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
