import 'package:shilao/domain/basics.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/widgets/sound_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('история показывает перевод, пиньинь и пробелы и звучит подряд', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('История со словами списка'));
    await tester.pumpAndSettle();
    expect(find.text('我家有五个人。'), findsOneWidget);
    expect(find.text('В моей семье пять человек.'), findsNothing);
    await tester.tap(find.text('Перевод'));
    await tester.tap(find.text('Пиньинь'));
    await tester.tap(find.text('Пробелы'));
    await tester.pumpAndSettle();
    expect(find.text('В моей семье пять человек.'), findsOneWidget);
    expect(find.text('我 家 有 五 个 人。'), findsOneWidget);
    expect(find.textContaining('Wǒ jiā yǒu wǔ gè rén.'), findsOneWidget);
    final list = app.storage.controller.topicLists(1).first;
    final text = app.storage.controller.texts.textsFor(list).first;
    await tester.tap(find.text('слушать подряд'));
    await tester.pumpAndSettle();
    expect(app.services.speaker.played, hasLength(text.sentences.length));
    final shown = <String>{text.code};
    for (var press = 0; press < 5; press += 1) {
      app.storage.clock.advance(const Duration(minutes: 1));
      await tester.tap(find.text('Новая история'));
      await tester.pumpAndSettle();
      shown.add(app.storage.controller.openStory(list).code);
    }
    expect(shown, hasLength(6));
    await close(tester, app);
  });

  testWidgets('предложение истории разбирается по словам', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('История со словами списка'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Разобрать предложение 2'));
    await tester.pumpAndSettle();
    expect(find.text('Грамматика'), findsOneWidget);
    expect(find.textContaining('Уточняет слово 爸爸'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Слово 我'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Уточняет слово 爸爸'), findsOneWidget);
    expect(find.text('Грамматика'), findsNothing);
    await tester.tap(tip('Вернуться к грамматике'));
    await tester.pumpAndSettle();
    expect(find.text('Грамматика'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('вставленный текст делится на предложения и объясняется', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.analysis);
    expect(tip('Назад'), findsNothing);
    await tester.enterText(
      find.byType(TextField),
      '1. 我把钥匙忘在家里了。\nЯ забыл ключи дома.\n2. 他比我大两岁。',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Я забыл ключи дома.'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Слово 钥匙'));
    await tester.pumpAndSettle();
    expect(find.text('прямое дополнение'), findsOneWidget);
    await tester.tap(find.text('他比我大两岁。'));
    await tester.pumpAndSettle();
    expect(app.services.translator.asked, ['他比我大两岁。']);
    expect(find.text('Перевод: 他比我大两岁。'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Слово 比'));
    await tester.pumpAndSettle();
    expect(find.text('Правило с этим словом'), findsOneWidget);
    expect(find.textContaining('кого сравнивают'), findsOneWidget);
    await openTab(tester, HomeTab.search);
    expect(find.textContaining('Разобрать'), findsNothing);
    await openTab(tester, HomeTab.analysis);
    expect(find.bySemanticsLabel('Слово 钥匙'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('без переводчика видны значения слов по порядку', (tester) async {
    final app = await launch(tester);
    final translator = app.services.translator;
    translator.finds = false;
    await openTab(tester, HomeTab.analysis);
    await tester.enterText(find.byType(TextField), '我喝茶。他喝水。');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(translator.asked, ['我喝茶。', '他喝水。']);
    expect(find.textContaining('чай'), findsWidgets);
    translator.works = false;
    await tester.enterText(find.byType(TextField), '你喝茶。他喝水。');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(translator.asked, hasLength(3));
    expect(find.textContaining('По словам: '), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('справочник открывает основы, грамматику и пиньинь', (
    tester,
  ) async {
    final app = await launch(tester);
    final speaker = app.services.speaker;
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^Основы,')));
    expect(find.text('Что мы учим'), findsOneWidget);
    for (final lesson in basicsLessons.skip(1)) {
      await press(tester, find.text(lesson.title).first);
    }
    await press(tester, find.bySemanticsLabel('Послушать 茶'));
    expect(speaker.played, hasLength(1));
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await press(tester, find.bySemanticsLabel(RegExp('^Грамматика,')));
    await tester.enterText(find.byType(TextField), '把');
    await tester.pumpAndSettle();
    await press(tester, find.text('把: что сделали с предметом'));
    await press(tester, find.byType(SoundButton).first);
    expect(speaker.played, hasLength(2));
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await press(tester, find.bySemanticsLabel(RegExp('^Пиньинь,')));
    await press(tester, find.bySemanticsLabel('bā, 八'));
    await press(tester, find.bySemanticsLabel('Начало zh'));
    await press(tester, find.bySemanticsLabel(RegExp('^zhōng, ')));
    expect(speaker.played, hasLength(4));
    await close(tester, app);
  });
}
