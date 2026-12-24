import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/study_settings.dart';

import 'stage.dart';

void main() {
  for (final theme in AppTheme.values) {
    testWidgets('снимки прогресса: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme, days: 24);
      final name = theme.name;
      listenToPairs(storage);
      await tester.tap(find.text('прогресс'));
      await save(tester, '${name}_g01_statistics');
      await tester.ensureVisible(find.text('Трудные слова'));
      await save(tester, '${name}_g02_statistics_bottom');
      await openByText(tester, 'цели');
      await save(tester, '${name}_g03_goals');
      await openByText(tester, 'HSK 3.0');
      await save(tester, '${name}_g04_levels');
      await openByText(tester, 'печати');
      await save(tester, '${name}_g05_seals');
      await tester.ensureVisible(find.text('Навыки'));
      await save(tester, '${name}_g06_seals_more');
      await closeStage(tester, storage);
    });
  }
}
