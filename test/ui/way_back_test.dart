import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/ui/home_shell.dart';

import '../support/app_fonts.dart';
import '../support/launched_app.dart';

void main() {
  setUpAll(loadAppFonts);

  Finder topics() {
    return find.text('Семья и люди');
  }

  Future<void> openLevel(WidgetTester tester) async {
    await openTab(tester, HomeTab.library);
    await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
    expect(topics(), findsOneWidget);
  }

  Future<void> pressBackButton(WidgetTester tester) async {
    final gesture = await tester.startGesture(
      const Offset(700, 400),
      kind: PointerDeviceKind.mouse,
      buttons: kBackMouseButton,
    );
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('Escape закрывает страницу, а на главной ничего не ломает', (
    tester,
  ) async {
    final app = await launch(tester);
    await openLevel(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(topics(), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^HSK 1,')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^HSK 1,')), findsOneWidget);
    await close(tester, app);
  });

  testWidgets('боковая кнопка мыши возвращает на шаг назад', (tester) async {
    final app = await launch(tester);
    await openLevel(tester);
    await press(tester, topics());
    expect(tip('История со словами списка'), findsOneWidget);
    await pressBackButton(tester);
    expect(tip('История со словами списка'), findsNothing);
    expect(topics(), findsOneWidget);
    await pressBackButton(tester);
    expect(topics(), findsNothing);
    await close(tester, app);
  });

  testWidgets('Escape закрывает окно поверх страницы, страница остаётся', (
    tester,
  ) async {
    final app = await launch(tester);
    await openLevel(tester);
    await press(tester, topics());
    final page = tip('История со словами списка');
    await press(tester, find.bySemanticsLabel(RegExp('^Слово|爸爸')).first);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(page, findsOneWidget);
    await close(tester, app);
  });
}
