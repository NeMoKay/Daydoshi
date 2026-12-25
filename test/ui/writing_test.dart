import 'package:shilao/domain/study_event.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/lesson/writing_board.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_fonts.dart';
import '../support/handwriting.dart';
import '../support/launched_app.dart';

void main() {
  setUpAll(loadAppFonts);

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

  testWidgets('нажатие на поле подсказывает черту, второе весь иероглиф', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.writing]);
    await press(tester, find.text('Начать урок'));
    final hand = Handwriting(tester);
    while (hand.exercise.isTracing) {
      await hand.writeStroke();
    }
    await hand.tapCorner();
    expect(find.text('Ещё одно нажатие покажет весь иероглиф'), findsOneWidget);
    expect(hand.exercise.showsNextStroke, isTrue);
    expect(hand.exercise.showsOutline, isFalse);
    await hand.tapCorner();
    expect(find.text('Обведи черту, которая движется'), findsOneWidget);
    expect(hand.exercise.showsOutline, isTrue);
    await hand.writeAll();
    expect(find.text('Готово, без ошибок'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('нажатие, которым торопят показ, не считается просьбой', (
    tester,
  ) async {
    final app = await launch(tester, modes: [StudyMode.writing]);
    await press(tester, find.text('Начать урок'));
    final hand = Handwriting(tester);
    final strokes = hand.exercise.shownCharacter.length;
    for (var stroke = 0; stroke < strokes - 1; stroke += 1) {
      await hand.writeStroke();
    }
    final last = hand.exercise.shownCharacter.medians.last;
    await hand.draw(last, pause: const Duration(milliseconds: 20));
    expect(hand.exercise.isCharacterComplete, isTrue);
    await hand.tapCorner();
    expect(hand.exercise.isCharacterComplete, isFalse);
    expect(hand.exercise.strokeIndex, 0);
    expect(hand.exercise.showsNextStroke, isFalse);
    expect(hand.exercise.mistakes, 0);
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
}
