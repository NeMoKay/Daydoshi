import 'package:daydoshi/domain/study_settings.dart';
import 'package:daydoshi/ui/daydoshi_app.dart';
import 'package:daydoshi/ui/home_shell.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/test_storage.dart';

Future<TestStorage> launch(
  WidgetTester tester, {
  Size size = const Size(1120, 700),
  AppTheme theme = AppTheme.mint,
  bool onboarded = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  late TestStorage storage;
  await tester.runAsync(() async {
    storage = await TestStorage.create();
  });
  storage.controller.changeSettings((current) {
    return current.copyWith(theme: theme, onboarded: onboarded);
  });
  await tester.pumpWidget(DaydoshiApp(controller: storage.controller));
  await tester.pumpAndSettle();
  return storage;
}

Future<void> close(WidgetTester tester, TestStorage storage) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(storage.dispose);
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('выбор на первом экране сохраняется даже при быстрых нажатиях', (
    tester,
  ) async {
    final storage = await launch(tester, onboarded: false);
    await tester.tap(find.text('HSK 2'));
    await tester.tap(find.text('Красно-чёрная'));
    await tester.tap(find.text('Начать учиться'));
    await tester.pumpAndSettle();
    final settings = storage.controller.settings;
    expect(settings.theme, AppTheme.daydoshi);
    expect(settings.knownLevel, 2);
    expect(settings.targetLevel, 3);
    expect(find.byType(HomeShell), findsOneWidget);
    await close(tester, storage);
  });

  testWidgets('урок проходится с клавиатуры и попадает в прогресс', (
    tester,
  ) async {
    final storage = await launch(tester);
    await tester.tap(find.text('Учить значение'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(storage.controller.totalAnswers, 0);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(storage.controller.totalAnswers, 1);
    expect(storage.controller.totalPassed, 0);

    var presses = 0;
    while (find.text('Урок пройден').evaluate().isEmpty && presses < 40) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      presses += 1;
    }
    expect(find.text('Урок пройден'), findsOneWidget);
    expect(find.textContaining('С ошибками: 1'), findsOneWidget);
    expect(storage.controller.learnedToday, 5);

    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(find.text('Цель на сегодня выполнена!'), findsOneWidget);
    expect(find.text('5 из 5'), findsOneWidget);
    await close(tester, storage);
  });

  testWidgets('мышью можно ответить, взять подсказку и отметить известное', (
    tester,
  ) async {
    final storage = await launch(tester);
    final first = storage.controller.todayPlan().allWords.first;
    await tester.tap(find.text('Учить значение'));
    await tester.pumpAndSettle();
    expect(find.text(first.pinyin), findsNothing);
    await tester.tap(find.byIcon(Icons.lightbulb_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text(first.pinyin), findsOneWidget);

    await tester.tap(find.text('Показать ответ'));
    await tester.pumpAndSettle();
    expect(find.text(first.gloss), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(storage.controller.totalPassed, 1);

    await tester.tap(find.byIcon(Icons.done_all_rounded));
    await tester.pumpAndSettle();
    expect(storage.controller.masteredTotal, 1);
    expect(find.text('1/5'), findsOneWidget);
    await close(tester, storage);
  });

  testWidgets('поиск показывает статью, а пустой запрос ничего не ломает', (
    tester,
  ) async {
    final storage = await launch(tester);
    await tester.tap(find.text('Поиск'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pingguo');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('苹果'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'щщщщ');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('ничего не нашлось'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Попробуйте, например:'), findsOneWidget);
    await close(tester, storage);
  });

  testWidgets('список из библиотеки добавляется в избранное', (tester) async {
    final storage = await launch(tester);
    await tester.tap(find.text('Библиотека'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Семья и люди'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.star_border_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Обучение'));
    await tester.pumpAndSettle();
    expect(find.text('Семья и люди · HSK 1'), findsOneWidget);
    await close(tester, storage);
  });

  for (final theme in AppTheme.values) {
    testWidgets('в самом маленьком окне всё помещается: ${theme.name}', (
      tester,
    ) async {
      final storage = await launch(
        tester,
        size: const Size(940, 600),
        theme: theme,
      );
      for (final tab in HomeTab.values) {
        await tester.tap(find.text(tab.title).first);
        await tester.pumpAndSettle();
        if (tab == HomeTab.progress) {
          await tester.tap(find.text('Статистика'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('HSK 3.0'));
          await tester.pumpAndSettle();
        }
      }
      await tester.tap(find.text('Обучение').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Учить значение'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Показать ответ'));
      await tester.pumpAndSettle();
      await close(tester, storage);
    });
  }
}
