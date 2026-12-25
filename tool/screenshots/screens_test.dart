import 'dart:io';
import 'dart:ui' as ui;

import 'package:shilao/app/opened_app.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_session.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/domain/syllable.dart';
import 'package:shilao/ui/shilao_app.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/app_fonts.dart';
import '../../test/support/handwriting.dart';
import '../../test/support/test_services.dart';
import '../../test/support/test_storage.dart';

const Size windowSize = Size(1120, 760);

Future<void> capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await save(tester, name);
}

Future<void> save(WidgetTester tester, String name) async {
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

Finder tip(String message) {
  return find.byWidgetPredicate((widget) {
    return widget is Tooltip && widget.message == message;
  });
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void studyFor(TestStorage storage, int days) {
  for (var day = 0; day < days; day += 1) {
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.todayPlan().tasks,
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

List<Syllable> almostRight(List<Syllable> expected) {
  final first = expected.first;
  return [
    Syllable(
      initial: first.initial,
      finale: first.finale,
      tone: first.tone % 4 + 1,
    ),
    ...expected.skip(1),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  for (final theme in AppTheme.values) {
    testWidgets('экраны темы ${theme.name}', (tester) async {
      debugDisableShadows = false;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = windowSize;
      addTearDown(tester.view.reset);

      late TestStorage storage;
      await tester.runAsync(() async {
        storage = await TestStorage.create();
      });
      final controller = storage.controller;
      final services = TestServices(coach: ScriptedCoach(hear: almostRight));
      void onlyMode(StudyMode mode) {
        controller.changeSettings((current) {
          return current.copyWith(lessonModes: [mode]);
        });
      }

      controller.changeSettings((current) {
        return current.copyWith(theme: theme);
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('screen'),
          child: ShilaoApp(
            app: OpenedApp(controller: controller, services: services.services),
          ),
        ),
      );
      final name = theme.name;
      await capture(tester, '${name}_01_welcome');

      await press(tester, find.text('Начать учиться'));
      studyFor(storage, 3);
      controller.toggleFavourite(controller.topicLists(1).first);
      await capture(tester, '${name}_02_home');
      await tester.drag(find.text('Избранное'), const Offset(0, -520));
      await capture(tester, '${name}_03_home_bottom');
      await tester.drag(find.text('Избранное'), const Offset(0, 900));
      await tester.pumpAndSettle();

      onlyMode(StudyMode.meaning);
      await tester.pumpAndSettle();
      await press(tester, find.text('Начать урок'));
      await capture(tester, '${name}_04_reading_front');
      await tester.tap(tip('Подсказка (H)'));
      await tester.pumpAndSettle();
      await tester.tap(tip('Подсказка (H)'));
      await capture(tester, '${name}_05_reading_back');
      await tester.tap(tip('Примеры (E)'));
      await capture(tester, '${name}_06_reading_examples');
      await tester.tap(tip('Вернуться к слову (E)'));
      await tester.pumpAndSettle();
      await tester.tap(tip('Знаю (2 или →)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 230));
      await save(tester, '${name}_07_answer_flies');
      await tester.pumpAndSettle();
      await press(tester, tip('Закончить урок'));

      await press(tester, find.text('Начать урок'));
      var answers = 0;
      while (find.text('Урок пройден').evaluate().isEmpty && answers < 60) {
        await tester.sendKeyEvent(
          answers == 1
              ? LogicalKeyboardKey.arrowLeft
              : LogicalKeyboardKey.arrowRight,
        );
        await tester.pumpAndSettle();
        answers += 1;
        if (answers == 5) {
          await save(tester, '${name}_28_combo');
        }
      }
      await capture(tester, '${name}_27_summary');
      await press(tester, find.text('Готово'));

      onlyMode(StudyMode.writing);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Начать урок'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      final hand = Handwriting(tester);
      await hand.writeStroke();
      await hand.writeStroke(release: false);
      await save(tester, '${name}_08_writing_trace');
      await tester.tap(tip('Закончить урок'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Начать урок'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      hand.exercise.writeFromMemory();
      await hand.writeStroke();
      await hand.tapCorner();
      await tester.pump(const Duration(milliseconds: 700));
      await save(tester, '${name}_29_writing_hint');
      await hand.tapCorner();
      await tester.pump(const Duration(milliseconds: 700));
      await save(tester, '${name}_30_writing_whole');
      await tester.tap(tip('Закончить урок'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));

      onlyMode(StudyMode.tones);
      await tester.pumpAndSettle();
      await press(tester, find.text('Начать урок'));
      await capture(tester, '${name}_22_tones');
      await tester.tap(tip('Подсказка (H)'));
      await capture(tester, '${name}_23_tone_guide');
      await tester.tap(find.text('Понятно'));
      await tester.pumpAndSettle();
      while (find.text('Какой тон ты слышишь?').evaluate().isNotEmpty) {
        await tester.sendKeyEvent(LogicalKeyboardKey.digit4);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await save(tester, '${name}_24_tones_answer');
      await press(tester, tip('Закончить урок'));

      onlyMode(StudyMode.pronunciation);
      await tester.pumpAndSettle();
      await press(tester, find.text('Начать урок'));
      await capture(tester, '${name}_09_speaking');
      await tester.tap(tip('Сказать слово'));
      await tester.pumpAndSettle();
      await tester.tap(tip('Закончить запись'));
      await capture(tester, '${name}_10_speaking_report');
      await press(tester, tip('Закончить урок'));

      await press(tester, find.text('поиск'));
      await tester.enterText(find.byType(TextField), 'корабль');
      await tester.pump(const Duration(milliseconds: 300));
      await capture(tester, '${name}_11_search');

      await press(tester, find.text('разбор'));
      await tester.enterText(find.byType(TextField), '他比我大两岁。');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      await capture(tester, '${name}_26_pasted');

      await press(tester, find.text('прогресс'));
      await press(tester, find.text('цели'));
      await capture(tester, '${name}_12_goals');
      await press(tester, find.text('статистика'));
      await capture(tester, '${name}_13_statistics');
      await press(tester, find.text('HSK 3.0'));
      await capture(tester, '${name}_14_levels');

      await press(tester, find.text('библиотека'));
      await capture(tester, '${name}_15_library');
      await press(tester, find.bySemanticsLabel(RegExp('^HSK 1,')));
      await capture(tester, '${name}_16_collection');
      await press(tester, find.text('Семья и люди'));
      await capture(tester, '${name}_17_list');
      await press(tester, find.text('爸爸'));
      await capture(tester, '${name}_18_word');
      await press(tester, tip('Закрыть'));
      await press(tester, tip('История со словами списка'));
      await press(tester, find.text('Перевод'));
      await press(tester, find.text('Пиньинь'));
      await capture(tester, '${name}_19_story');
      await press(tester, tip('Разобрать предложение 2'));
      await capture(tester, '${name}_25_analysis');
      await press(tester, tip('Назад'));
      await press(tester, tip('Назад'));
      await press(tester, tip('Назад'));
      await press(tester, tip('Назад'));

      await press(tester, find.text('настройки'));
      await capture(tester, '${name}_20_settings');
      await press(tester, find.text('Стандартный'));
      await capture(tester, '${name}_21_choice');
      await press(tester, find.text('Отменить'));

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(storage.dispose);
      debugDisableShadows = true;
    });
  }
}
