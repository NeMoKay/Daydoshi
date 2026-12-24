import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/widgets/sign_sketch.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';
import '../support/sketching.dart';

void main() {
  setUpAll(loadAppFonts);

  Finder signChoice(String sign) {
    return find.bySemanticsLabel(RegExp('^Иероглиф $sign'));
  }

  testWidgets('нарисованный иероглиф находится и открывает слова с ним', (
    tester,
  ) async {
    final app = await launch(tester);
    final strokes = app.storage.controller.strokesFor('朋')!.medians;
    await openTab(tester, HomeTab.search);
    await press(tester, tip('Нарисовать иероглиф'));
    expect(find.text('Нарисуй иероглиф'), findsOneWidget);
    expect(signChoice('朋'), findsNothing);
    await sketch(tester, strokes);
    await tester.pumpAndSettle();
    expect(signChoice('朋'), findsOneWidget);
    await press(tester, signChoice('朋'));
    expect(find.text('朋友'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('черту в рисунке можно убрать, а рисунок стереть', (
    tester,
  ) async {
    final app = await launch(tester);
    final strokes = app.storage.controller.strokesFor('大')!.medians;
    await openTab(tester, HomeTab.search);
    await press(tester, tip('Нарисовать иероглиф'));
    await sketch(tester, strokes);
    await tester.pumpAndSettle();
    expect(signChoice('大'), findsOneWidget);
    await press(tester, tip('Убрать последнюю черту'));
    final left = tester.widget<SignSketch>(find.byType(SignSketch)).strokes;
    expect(left, hasLength(strokes.length - 1));
    await press(tester, tip('Стереть всё'));
    expect(tester.widget<SignSketch>(find.byType(SignSketch)).strokes, isEmpty);
    expect(signChoice('大'), findsNothing);
    await press(tester, tip('Закрыть рисование'));
    expect(find.byType(SignSketch), findsNothing);
    await close(tester, app);
  });

  for (final theme in AppTheme.values) {
    testWidgets('на карточке слова видно, из чего иероглиф: ${theme.name}', (
      tester,
    ) async {
      final app = await launch(tester, theme: theme);
      await openTab(tester, HomeTab.search);
      await tester.enterText(find.byType(TextField), '妈妈');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await press(tester, find.text('妈妈').last);
      expect(find.text('Из чего состоит'), findsOneWidget);
      expect(find.text('Чтение подсказывает 马 mǎ'), findsOneWidget);
      await press(tester, tip('Где ещё есть 女'));
      expect(find.text('женщина'), findsWidgets);
      expect(find.textContaining('из твоих слов'), findsOneWidget);
      await close(tester, app);
    });
  }
}
