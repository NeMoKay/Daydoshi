import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/word.dart';
import 'package:shilao/ui/widgets/part_dialog.dart';
import 'package:shilao/ui/widgets/word_details.dart';

import '../../test/support/test_storage.dart';
import 'stage.dart';

const List<String> _shown = ['妈妈', '爱', '学习', '一', '电影院'];

Word _word(TestStorage storage, String hanzi) {
  return storage.controller.courseWord(hanzi)!;
}

void main() {
  for (final theme in AppTheme.values) {
    testWidgets('снимки разбора иероглифа: ${theme.name}', (tester) async {
      final storage = await openStage(tester, theme);
      final context = tester.element(find.byType(Scaffold).first);
      for (final (index, hanzi) in _shown.indexed) {
        showWordDialog(context, _word(storage, hanzi));
        await save(tester, '${theme.name}_s0${index + 1}');
        await back(tester);
      }
      final breakdown = storage.controller.signs.breakdownOf('请')!;
      showPartDialog(context, breakdown.parts.first);
      await save(tester, '${theme.name}_s09');
      await back(tester);
      await closeStage(tester, storage);
    });
  }
}
