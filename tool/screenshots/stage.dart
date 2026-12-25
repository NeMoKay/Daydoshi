import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/app/opened_app.dart';
import 'package:shilao/app/services.dart';
import 'package:shilao/domain/practice/practice_log.dart';
import 'package:shilao/domain/practice/tone_pairs.dart';
import 'package:shilao/domain/study_session.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/shilao_app.dart';

import '../../test/support/app_fonts.dart';
import '../../test/support/test_services.dart';
import '../../test/support/test_storage.dart';

const Size windowSize = Size(1160, 720);
const double windowRatio = 1.25;

Future<void> save(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('screen')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: windowRatio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final folder = Platform.environment['SCREENSHOTS'] ?? 'build/screenshots';
    final file = File('$folder/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}

void studyFor(TestStorage storage, int days) {
  for (var day = 0; day < days; day += 1) {
    final session = StudySession(
      title: 'Урок',
      tasks: storage.controller.todayPlan().tasks,
    );
    var step = 0;
    while (!session.isComplete) {
      storage.controller.answer(session, passed: step % 5 != 3);
      storage.clock.advance(const Duration(seconds: 8));
      step += 1;
    }
    storage.clock.advance(const Duration(days: 1));
  }
}

void listenToPairs(TestStorage storage) {
  for (final (index, pair) in TonePair.all.indexed) {
    if (index % 7 == 5) {
      continue;
    }
    for (var step = 0; step < 6; step += 1) {
      storage.controller.recordPractice(
        PracticeKind.tonePair,
        topic: pair.code,
        passed: (step + index) % 6 >= index % 5,
      );
    }
  }
}

Future<void> back(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pumpAndSettle();
}

Future<TestStorage> openStage(
  WidgetTester tester,
  AppTheme theme, {
  int days = 9,
  Size size = windowSize,
  PronunciationCoach? coach,
}) async {
  debugDisableShadows = false;
  tester.view.physicalSize = size * windowRatio;
  tester.view.devicePixelRatio = windowRatio;
  addTearDown(tester.view.reset);
  late TestStorage storage;
  await tester.runAsync(() async {
    await loadAppFonts();
    storage = await TestStorage.create(now: DateTime(2026, 12, 14, 12));
  });
  storage.controller.changeSettings((current) {
    return current.copyWith(
      onboarded: true,
      theme: theme,
      movesScenes: false,
      dailyGoal: 6,
    );
  });
  studyFor(storage, days);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('screen'),
      child: ShilaoApp(
        app: OpenedApp(
          controller: storage.controller,
          services: AppServices(
            speaker: SilentSpeaker(),
            files: MemoryFiles(),
            coach: coach,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return storage;
}

Future<void> closeStage(WidgetTester tester, TestStorage storage) async {
  await tester.runAsync(storage.dispose);
  debugDisableShadows = true;
}

Future<void> openByText(WidgetTester tester, String title) async {
  await tester.ensureVisible(find.text(title));
  await tester.pumpAndSettle();
  await tester.tap(find.text(title));
  await tester.pumpAndSettle();
}

Finder tip(String message) {
  return find.byWidgetPredicate((widget) {
    return widget is Tooltip && widget.message == message;
  });
}
