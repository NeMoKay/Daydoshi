import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/achievements.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/widgets/sound_button.dart';
import 'package:shilao/ui/widgets/talking_head.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> returnHome(WidgetTester tester) async {
    final home = find.text(HomeTab.progress.title);
    for (var step = 0; step < 6 && home.evaluate().isEmpty; step += 1) {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }
    expect(home, findsOneWidget);
  }

  Future<void> openSeals(WidgetTester tester) async {
    await openTab(tester, HomeTab.progress);
    await tester.tap(find.text('печати'));
    await tester.pumpAndSettle();
  }

  testWidgets('без ответов печатей нет, тайные не выдают себя', (tester) async {
    final app = await launch(tester);
    await openSeals(tester);
    final total = Achievement.all.length;
    expect(find.text('Собрано 0 из $total'), findsOneWidget);
    expect(find.text('Любопытство'), findsNothing);
    expect(find.text('Секрет'), findsWidgets);
    expect(find.text('Нужно случайно наткнуться'), findsWidgets);
    await close(tester, app);
  });

  testWidgets('голова за кнопкой звука приносит тайную печать', (tester) async {
    final app = await launch(tester);
    final controller = app.storage.controller;
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    await press(tester, find.text('Семья и люди'));
    await press(tester, tip('История со словами списка'));
    await press(tester, tip('Разобрать предложение 2'));
    final place = tester.getCenter(find.byType(SoundButton).first);
    for (var count = 0; count < 20; count += 1) {
      await tester.tapAt(place);
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.byType(TalkingHead), findsOneWidget);
    expect(controller.facts.surprises, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    await returnHome(tester);
    await openSeals(tester);
    expect(find.text('Собрано 1 из ${Achievement.all.length}'), findsOneWidget);
    expect(find.text('Любопытство'), findsOneWidget);
    expect(controller.seals.keys, {'surprise'});
    await close(tester, app);
  });
}
