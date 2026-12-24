import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/study_settings.dart';

import '../../test/support/sketching.dart';
import 'stage.dart';

void main() {
  for (final theme in AppTheme.values) {
    testWidgets('снимки поиска рисованием: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme);
      await openByText(tester, 'поиск');
      await tester.tap(tip('Нарисовать иероглиф'));
      await save(tester, '${theme.name}_d01');
      final friend = storage.controller.strokesFor('朋')!;
      await sketch(tester, friend.medians.take(6).toList());
      await save(tester, '${theme.name}_d02');
      await sketch(tester, friend.medians.skip(6).toList());
      await save(tester, '${theme.name}_d03');
      await tester.tap(find.bySemanticsLabel(RegExp('^Иероглиф 朋')));
      await save(tester, '${theme.name}_d04');
      await tester.tap(find.text('朋友'));
      await save(tester, '${theme.name}_d05');
      await closeStage(tester, storage);
    });
  }
}
