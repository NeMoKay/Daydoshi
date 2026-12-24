import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/practice/mock_exam.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/practice/tone_pairs.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/word.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/practice/gap_screen.dart';
import 'package:shilao/ui/practice/phrase_board.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';

const List<LogicalKeyboardKey> _digits = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
];
final RegExp _wordAsset = RegExp(r'words/(\d+)\.m4a$');

void main() {
  setUpAll(loadAppFonts);

  Future<void> type(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Word heardWord(Launched app) {
    final asset = app.services.speaker.played.last;
    final id = int.parse(_wordAsset.firstMatch(asset)!.group(1)!);
    return app.storage.controller.wordById(id)!;
  }

  PracticeCount answersOf(Launched app, PracticeKind kind) {
    return app.storage.controller.practiceLog.of(kind);
  }

  Future<void> openPractice(WidgetTester tester, String title) async {
    await openTab(tester, HomeTab.practice);
    await press(tester, find.text(title).first);
  }

  testWidgets('пары тонов угадываются на слух с клавиатуры', (tester) async {
    final app = await launch(tester);
    await openPractice(tester, 'Слушать');
    for (var step = 0; step < TonePairTrainer.lessonSize; step += 1) {
      final pair = TonePair.of(heardWord(app))!;
      final second = step == 0 ? pair.second % 4 + 1 : pair.second;
      await type(tester, _digits[pair.first - 1]);
      await type(tester, _digits[second - 1]);
      await type(tester, LogicalKeyboardKey.enter);
    }
    await tester.pumpAndSettle();
    final answers = answersOf(app, PracticeKind.tonePair);
    expect(answers.answers, 12);
    expect(answers.passed, greaterThanOrEqualTo(11));
    expect(find.text('Верно: ${answers.passed} из 12.'), findsOneWidget);
    await press(tester, find.text('Готово'));
    expect(find.byType(HomeShell), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('фраза собирается мышкой, ошибка показывает верный порядок', (
    tester,
  ) async {
    final app = await launch(tester);
    await openPractice(tester, 'Собери фразу');
    final board = tester.widget<PhraseBoard>(find.byType(PhraseBoard));
    final exercise = board.exercise;
    for (final tile in exercise.answer) {
      final index =
          [for (var place = 0; place < exercise.tiles.length; place += 1) place]
              .firstWhere((place) {
                return exercise.tiles[place].text == tile.text &&
                    !exercise.isPlaced(place);
              });
      await tester.tap(find.byKey(ValueKey('tile $index')));
      await tester.pumpAndSettle();
    }
    await press(tester, find.text('Проверить'));
    expect(answersOf(app, PracticeKind.phrase).passed, 1);
    await press(tester, find.text('Дальше'));
    final next = tester.widget<PhraseBoard>(find.byType(PhraseBoard)).exercise;
    for (var index = 0; index < next.answer.length; index += 1) {
      await tester.tap(find.byKey(ValueKey('tile $index')));
      await tester.pumpAndSettle();
    }
    await press(tester, find.text('Проверить'));
    expect(answersOf(app, PracticeKind.phrase).answers, 2);
    expect(answersOf(app, PracticeKind.phrase).passed, 1);
    expect(find.textContaining(next.example.translation), findsWidgets);
    await close(tester, app);
  });

  testWidgets('в диктанте фраза сначала звучит, перевода не видно', (
    tester,
  ) async {
    final app = await launch(tester);
    await openPractice(tester, 'Диктант');
    final board = tester.widget<PhraseBoard>(find.byType(PhraseBoard));
    expect(app.services.speaker.played, hasLength(1));
    expect(find.text(board.exercise.example.translation), findsNothing);
    await close(tester, app);
  });

  testWidgets('пропуск принимает верное слово и копит серию', (tester) async {
    final app = await launch(tester, theme: AppTheme.daydoshi);
    await openPractice(tester, 'Вставь слово');
    for (var step = 0; step < 8; step += 1) {
      final gap = tester.widget<GapCard>(find.byType(GapCard).last).exercise;
      await type(tester, _digits[gap.options.indexOf(gap.word)]);
      await type(tester, LogicalKeyboardKey.enter);
    }
    await tester.pumpAndSettle();
    expect(find.text('Без единой ошибки'), findsOneWidget);
    expect(answersOf(app, PracticeKind.gap).passed, 8);
    await close(tester, app);
  });

  testWidgets('экзамен спрашивает о пропущенном и показывает баллы', (
    tester,
  ) async {
    final app = await launch(tester);
    await openPractice(tester, 'Пробный HSK 1');
    expect(app.services.speaker.played, hasLength(1));
    for (var step = 0; step < MockExam.size; step += 1) {
      await type(tester, LogicalKeyboardKey.digit1);
      await type(tester, LogicalKeyboardKey.enter);
    }
    await tester.pumpAndSettle();
    expect(find.text('Закончить экзамен?'), findsOneWidget);
    expect(find.textContaining('Вопросов без ответа: 4'), findsOneWidget);
    await press(tester, find.text('Закончить').last);
    expect(answersOf(app, PracticeKind.exam).answers, 1);
    final score = app.storage.controller.bestExam(1);
    expect(find.textContaining('$score из 100'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('экзамен заканчивается сам, когда вышло время', (tester) async {
    final app = await launch(tester);
    await openPractice(tester, 'Пробный HSK 1');
    await tester.pump(MockExam.timeLimit);
    await tester.pumpAndSettle();
    expect(find.text('Пока не сдан'), findsOneWidget);
    expect(answersOf(app, PracticeKind.exam).answers, 1);
    expect(answersOf(app, PracticeKind.exam).passed, 0);
    await tester.pump(const Duration(minutes: 1));
    expect(answersOf(app, PracticeKind.exam).answers, 1);
    await close(tester, app);
  });
}
