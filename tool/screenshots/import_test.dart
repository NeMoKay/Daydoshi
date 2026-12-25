import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';

import 'stage.dart';

const String _deck =
    '爱[愛]\tai4\tverb love\n你好\tnǐ hǎo\tпривет\n'
    '黑客松\thei1ke4song1\tхакатон\n海盗[海盜]\thai3dao4\tpirate\n'
    '草帽一伙\tcao3mao4 yi1huo3\tкоманда Соломенной Шляпы\n䶮䶮\n';

void main() {
  for (final theme in AppTheme.values) {
    for (final size in const [Size(1160, 720), Size(940, 600)]) {
      final name = '${theme.name}_${size.width.round()}';
      testWidgets('снимки вставки слов: $name', (tester) async {
        final storage = await openStage(tester, theme, days: 0, size: size);
        storage.controller.createList('Моя колода');
        await tester.tap(find.text('библиотека'));
        await tester.pumpAndSettle();
        await openByText(tester, 'Моя колода');
        await openByText(tester, 'Добавить слова');
        await save(tester, '${name}_i01_empty');
        await tester.enterText(find.byType(TextField).last, _deck);
        await save(tester, '${name}_i02_found');
        await openByText(tester, 'Как их выгрузить');
        await save(tester, '${name}_i03_sources');
        await openByText(tester, 'Понятно');
        await openByText(tester, 'Добавить');
        await save(tester, '${name}_i04_added');
        await closeStage(tester, storage);
      });
    }
  }
}
