import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/practice/gap_screen.dart';
import 'package:shilao/ui/practice/phrase_board.dart';

import 'stage.dart';

void main() {
  for (final theme in AppTheme.values) {
    testWidgets('снимки тренировок: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme);
      final name = theme.name;

      await tester.tap(find.text('практика'));
      await save(tester, '${name}_p01_empty');
      listenToPairs(storage);
      await save(tester, '${name}_p02_practice');

      await tester.tap(find.text('Слушать'));
      await save(tester, '${name}_p03_pairs');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
      await save(tester, '${name}_p04_pairs_answer');
      for (var step = 0; step < 40; step += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
        await tester.pump(const Duration(milliseconds: 400));
        if (find.text('Готово').evaluate().isNotEmpty) {
          break;
        }
      }
      await save(tester, '${name}_p05_pairs_summary');
      await tester.ensureVisible(find.text('Готово'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Готово'));
      await tester.pumpAndSettle();

      await openByText(tester, 'Собери фразу');
      await save(tester, '${name}_p06_phrase');
      for (final key in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.digit5,
        LogicalKeyboardKey.digit6,
        LogicalKeyboardKey.digit7,
        LogicalKeyboardKey.digit8,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await save(tester, '${name}_p07_phrase_answer');
      await back(tester);

      await openByText(tester, 'Диктант');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await save(tester, '${name}_p08_dictation');
      expect(find.byType(PhraseBoard), findsOneWidget);
      await back(tester);

      await openByText(tester, 'Вставь слово');
      await save(tester, '${name}_p09_gap');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await save(tester, '${name}_p10_gap_answer');
      expect(find.byType(GapCard), findsOneWidget);
      await back(tester);

      await openByText(tester, 'Пробный HSK 1');
      await save(tester, '${name}_p11_exam');
      for (var step = 0; step < 25; step += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
        await tester.pump(const Duration(milliseconds: 60));
        if (step == 11) {
          await save(tester, '${name}_p12_exam_reading');
        }
        if (step == 22) {
          await save(tester, '${name}_p13_exam_order');
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pumpAndSettle();
      if (find.text('Закончить').evaluate().length > 1) {
        await tester.tap(find.text('Закончить').last);
        await tester.pumpAndSettle();
      }
      await save(tester, '${name}_p14_exam_result');
      await closeStage(tester, storage);
    });
  }
}
