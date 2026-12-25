import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';

import 'stage.dart';

void main() {
  for (final theme in AppTheme.values) {
    for (final size in const [Size(1160, 720), Size(940, 600)]) {
      final name = '${theme.name}_${size.width.round()}';
      testWidgets('снимки истории: $name', (tester) async {
        final storage = await openStage(tester, theme, days: 0, size: size);
        final controller = storage.controller;
        final list = controller.topicLists(1).first;
        controller.keepPlaceInStory(list, controller.openStory(list), 4);
        await tester.tap(find.text('библиотека'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(RegExp('^HSK 1,')));
        await tester.pumpAndSettle();
        await openByText(tester, 'Семья и люди');
        await tester.tap(tip('История со словами списка'));
        await save(tester, '${name}_h01_paused');
        await openByText(tester, 'Пиньинь');
        await openByText(tester, 'Перевод');
        await save(tester, '${name}_h02_layers');
        await closeStage(tester, storage);
      });
    }
  }
}
