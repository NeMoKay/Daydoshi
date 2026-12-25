import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/widgets/word_details.dart';

import '../../test/support/app_fonts.dart';
import '../../test/support/test_services.dart';
import 'speaking.dart';
import 'stage.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final theme in AppTheme.values) {
    for (final size in const [windowSize, Size(940, 600)]) {
      testWidgets('снимки голоса в карточке: ${theme.name} $size', (
        tester,
      ) async {
        final storage = await openStage(
          tester,
          theme,
          size: size,
          coach: ScriptedCoach(hear: withMistakes),
        );
        final name = '${theme.name}_${size.width.round()}';
        storage.controller.changeSettings((current) {
          return current.copyWith(lessonModes: [StudyMode.meaning]);
        });
        await tester.pumpAndSettle();
        await tester.tap(find.text('Начать урок'));
        await save(tester, '${name}_v01_card');
        await tester.tap(tip('Сказать вслух (V)'));
        await save(tester, '${name}_v02_listening');
        await tester.tap(tip('Закончить запись (V)'));
        await save(tester, '${name}_v03_report');
        await tester.tap(tip('Вернуться к слову (V)'));
        await save(tester, '${name}_v04_word');
        await tester.tap(tip('Закончить урок'));
        await tester.pumpAndSettle();
        final word = storage.controller.topicLists(1)[1].words[2];
        showWordDialog(tester.element(find.text('Начать урок')), word);
        await save(tester, '${name}_v05_window');
        await tester.ensureVisible(find.text('Сказать'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Сказать'));
        await tester.pumpAndSettle();
        await tester.tap(tip('Сказать слово').last);
        await tester.pumpAndSettle();
        await tester.tap(tip('Закончить запись').last);
        await save(tester, '${name}_v06_dialog');
        await closeStage(tester, storage);
      });
    }
  }
}
