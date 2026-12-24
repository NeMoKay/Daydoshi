import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';

import 'stage.dart';

void main() {
  for (final theme in AppTheme.values) {
    testWidgets('снимки поиска и разбора: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme);
      final name = theme.name;
      await tester.tap(find.text('поиск'));
      await save(tester, '${name}_q01_search_empty');
      await tester.enterText(find.byType(TextField), 'море');
      await tester.pump(const Duration(seconds: 1));
      await save(tester, '${name}_q02_search');
      await tester.enterText(find.byType(TextField), 'ъъъъ');
      await tester.pump(const Duration(seconds: 1));
      await save(tester, '${name}_q03_search_nothing');
      await tester.tap(find.text('разбор'));
      await save(tester, '${name}_q04_analysis_empty');
      await openByText(tester, 'Разобрать пример');
      await tester.pump(const Duration(seconds: 1));
      await save(tester, '${name}_q05_analysis');
      await tester.tap(find.bySemanticsLabel('Слово 在').first);
      await save(tester, '${name}_q06_analysis_word');
      await closeStage(tester, storage);
    });

    testWidgets('снимки библиотеки и настроек: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme);
      final name = theme.name;
      await tester.tap(find.text('библиотека'));
      await save(tester, '${name}_q10_library');
      await tester.tap(find.bySemanticsLabel(RegExp('^HSK 1,')));
      await tester.pumpAndSettle();
      await openByText(tester, 'Семья и люди');
      await save(tester, '${name}_q10_list');
      await tester.tap(tip('История со словами списка'));
      await save(tester, '${name}_q11_story');
      await back(tester);
      await back(tester);
      await back(tester);
      for (final (index, page) in const [
        'Основы',
        'Грамматика',
        'Пиньинь',
      ].indexed) {
        await openByText(tester, page);
        await save(tester, '${name}_q${12 + index}_reference');
        await back(tester);
      }
      await tester.tap(find.text('настройки'));
      await save(tester, '${name}_q15_settings');
      await tester.ensureVisible(find.text('Обучение'));
      await save(tester, '${name}_q16_settings_middle');
      await tester.ensureVisible(find.text('Откуда слова, голос и шрифты'));
      await save(tester, '${name}_q17_settings_bottom');
      await closeStage(tester, storage);
    });
  }
}
