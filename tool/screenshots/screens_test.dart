import 'dart:io';
import 'dart:ui' as ui;

import 'package:daydoshi/domain/study_session.dart';
import 'package:daydoshi/domain/study_settings.dart';
import 'package:daydoshi/ui/daydoshi_app.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/app_fonts.dart';
import '../../test/support/test_storage.dart';

const Size windowSize = Size(1120, 760);

Future<void> capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('screen')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final folder = Platform.environment['SCREENSHOTS'] ?? 'build/screenshots';
    final file = File('$folder/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

Future<void> studyFor(TestStorage storage, int days) async {
  for (var day = 0; day < days; day += 1) {
    final session = StudySession(
      title: 'Урок',
      words: storage.controller.todayPlan().allWords,
    );
    var step = 0;
    while (!session.isComplete) {
      storage.controller.answer(session, passed: step % 7 != 3);
      storage.clock.advance(const Duration(seconds: 8));
      step += 1;
    }
    storage.clock.advance(const Duration(days: 1));
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final theme in AppTheme.values) {
    testWidgets('экраны темы ${theme.name}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = windowSize;
      addTearDown(tester.view.reset);

      late TestStorage storage;
      await tester.runAsync(() async {
        storage = await TestStorage.create();
      });
      final controller = storage.controller;
      controller.changeSettings((current) {
        return current.copyWith(theme: theme);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('screen'),
          child: DaydoshiApp(controller: controller),
        ),
      );
      final name = theme.name;
      await capture(tester, '${name}_01_welcome');

      await tester.tap(find.text('Начать учиться'));
      await capture(tester, '${name}_02_first_lesson');

      await studyFor(storage, 5);
      controller.toggleFavourite(controller.topicLists(1).first);
      await capture(tester, '${name}_03_learn');

      await tester.tap(find.text('Учить значение'));
      await capture(tester, '${name}_04_card_front');
      await tester.tap(find.text('Показать ответ'));
      await capture(tester, '${name}_05_card_back');
      await tester.tap(find.bySemanticsLabel('Закончить урок'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Поиск'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'корабль');
      await tester.pump(const Duration(milliseconds: 300));
      await capture(tester, '${name}_06_search');

      await tester.tap(find.text('Прогресс'));
      await capture(tester, '${name}_07_goals');
      await tester.tap(find.text('Статистика'));
      await capture(tester, '${name}_08_statistics');
      await tester.tap(find.text('HSK 3.0'));
      await capture(tester, '${name}_09_levels');

      await tester.tap(find.text('Библиотека'));
      await capture(tester, '${name}_10_library');
      await tester.tap(find.text('Семья и люди'));
      await capture(tester, '${name}_11_list');
      await tester.tap(find.text('爸爸'));
      await capture(tester, '${name}_12_word');
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Назад'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Настройки'));
      await capture(tester, '${name}_13_settings');

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(storage.dispose);
    });
  }
}
