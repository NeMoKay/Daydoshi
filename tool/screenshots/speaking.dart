import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/syllable.dart';

import '../../test/support/test_services.dart';
import 'stage.dart';

List<Syllable?> withMistakes(List<Syllable> expected) {
  return [
    for (final (index, syllable) in expected.indexed)
      switch (index) {
        1 => syllable.copyWith(tone: syllable.tone % 4 + 1),
        2 => syllable.copyWith(initial: 'z', tone: syllable.tone % 4 + 1),
        4 => null,
        6 => syllable.copyWith(finale: 'ang'),
        _ => syllable,
      },
  ];
}

void photographSpeaking(AppTheme theme) {
  for (final size in const [windowSize, Size(940, 600)]) {
    testWidgets('снимки фраз: ${theme.name} $size', (tester) async {
      var clean = false;
      final storage = await openStage(
        tester,
        theme,
        size: size,
        coach: ScriptedCoach(
          hear: (expected) {
            return clean ? expected : withMistakes(expected);
          },
        ),
      );
      final name = '${theme.name}_${size.width.round()}';

      await tester.tap(find.text('практика'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Скажи фразу'));
      await save(tester, '${name}_s01_practice');
      await tester.tap(find.text('Скажи фразу'));
      await save(tester, '${name}_s02_phrase');
      await tester.tap(tip('Сказать фразу'));
      await tester.pump();
      await tester.pump();
      await save(tester, '${name}_s03_listening');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await save(tester, '${name}_s04_mistakes');
      clean = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await save(tester, '${name}_s05_clean');
      for (var step = 0; step < 7; step += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
      clean = false;
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await save(tester, '${name}_s06_long');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await save(tester, '${name}_s07_summary');
      await tester.ensureVisible(find.text('Готово'));
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('разбор'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(EditableText).first,
        '因为今天下雨，所以我们不去公园了。',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await save(tester, '${name}_s08_analysis');
      await tester.tap(find.text('Сказать вслух'));
      await tester.pumpAndSettle();
      await tester.tap(tip('Сказать фразу'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await save(tester, '${name}_s09_dialog');
      await closeStage(tester, storage);
    });
  }
}
