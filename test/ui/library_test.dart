import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/widgets/collection_look.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('поиск показывает статью, а пустой запрос ничего не ломает', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), 'pingguo');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('苹果'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'щщщщ');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ничего не нашлось'), findsOneWidget);
    await tester.tap(tip('Очистить'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Найди любое слово'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('список из коллекции добавляется в избранное', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await tester.tap(tip('В избранное'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await tester.tap(tip('Назад'));
    await tester.pumpAndSettle();
    await openTab(tester, HomeTab.learn);
    expect(find.text('Семья и люди'), findsOneWidget);
    await close(tester, app);
  });

  for (final theme in AppTheme.values) {
    testWidgets('коллекции открываются до истории: ${theme.name}', (
      tester,
    ) async {
      final app = await launch(
        tester,
        size: const Size(940, 600),
        theme: theme,
      );
      final controller = app.storage.controller;
      expect(controller.collections, hasLength(3));
      for (final collection in controller.collections) {
        await openTab(tester, HomeTab.library);
        await press(
          tester,
          find.bySemanticsLabel(RegExp('^${collection.title},')),
        );
        expect(find.byType(CollectionBanner), findsOneWidget);
        await press(tester, find.text(collection.sections.first.title));
        expect(find.textContaining('HSK 9'), findsNothing);
        await tester.tap(tip('История со словами списка'));
        await tester.pumpAndSettle();
        final text = controller.openStory(collection.sections.first);
        expect(find.text(text.sentences.first.chinese), findsOneWidget);
        for (var step = 0; step < 3; step += 1) {
          await tester.tap(tip('Назад'));
          await tester.pumpAndSettle();
        }
      }
      await close(tester, app);
    });
  }

  testWidgets('свой список создаётся, наполняется текстом и печатается', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel('Новый список'));
    await tester.enterText(find.byType(TextField).last, 'Море');
    await tester.pump();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Добавить слова'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      '海盗\n船长\nъъъ\n宝藏 bǎozàng сокровище',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Найдено: 3 слова'), findsOneWidget);
    await tester.tap(find.text('Добавить'));
    await tester.pumpAndSettle();
    expect(find.text('海盗'), findsOneWidget);
    expect(find.text('сокровище'), findsOneWidget);

    await tester.tap(tip('Сделать прописи в PDF'));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('3').last);
      await tester.pump();
      for (var wait = 0; wait < 100; wait += 1) {
        if (app.services.files.saved.isNotEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(app.services.files.saved.single.name, 'Прописи — Море');
    expect(app.services.files.saved.single.bytes.length, greaterThan(1000));
    await close(tester, app);
  });

  testWidgets('карточки из Anki открываются файлом и попадают в список', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel('Новый список'));
    await tester.enterText(find.byType(TextField).last, 'Моя колода');
    await tester.pump();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Добавить слова'));
    await tester.pumpAndSettle();

    await press(tester, find.text('Как их выгрузить'));
    expect(find.text('Откуда взять слова'), findsOneWidget);
    await press(tester, find.text('Понятно'));

    app.services.files.nextText = 'просто письмо';
    await press(tester, find.text('Взять слова из файла'));
    expect(find.text('В этом файле нет китайских слов.'), findsOneWidget);

    app.services.files.nextText =
        '#separator:tab\n#html:true\n'
        '海盗[海盜]\thai3dao4\t<b>пират</b>\n黑客松\thei1ke4song1\tхакатон\n';
    await press(tester, find.text('Взять слова из файла'));
    expect(find.text('Найдено: 2 слова'), findsOneWidget);
    expect(find.textContaining('黑客松 hēikèsōng — хакатон'), findsOneWidget);
    await press(tester, find.text('Добавить'));
    expect(find.text('Добавлено: 2 слова.'), findsOneWidget);
    expect(find.text('黑客松'), findsOneWidget);
    expect(find.text('хакатон'), findsOneWidget);

    await press(tester, find.text('Добавить слова'));
    await press(tester, find.text('Взять слова из файла'));
    await press(tester, find.text('Добавить'));
    expect(find.text('Эти слова уже есть в списке.'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('у слова без знака тона подписан нейтральный тон', (
    tester,
  ) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), '吗');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('нейтральный тон'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '妈妈');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ma — нейтральный тон'), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('слово из словаря добавляется в новый список', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.search);
    await tester.enterText(find.byType(TextField), '海盗');
    await tester.pump(const Duration(milliseconds: 300));
    await press(tester, find.text('В список').first);
    await tester.tap(find.text('Создать новый список'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Пираты');
    await tester.pump();
    await tester.tap(find.text('Создать'));
    await tester.pumpAndSettle();
    final list = app.storage.controller.ownLists.single;
    expect(list.title, 'Пираты');
    expect(list.words.single.hanzi, '海盗');
    await close(tester, app);
  });

  testWidgets('на карточке слова видно традиционное написание', (tester) async {
    final app = await launch(tester);
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await press(tester, find.text('爸爸'));
    expect(find.textContaining('Традиционные'), findsNothing);
    await tester.tap(tip('Закрыть'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('妈妈'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await press(tester, find.text('妈妈'));
    expect(find.text('Традиционные: 媽媽'), findsOneWidget);
    await close(tester, app);
  });
}
