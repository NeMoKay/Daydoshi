import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shilao/app/opened_app.dart';
import 'package:shilao/domain/study_event.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/home_shell.dart';
import 'package:shilao/ui/shilao_app.dart';

import 'test_services.dart';
import 'test_storage.dart';

class Launched {
  const Launched(this.storage, this.services);

  final TestStorage storage;
  final TestServices services;
}

Future<Launched> launch(
  WidgetTester tester, {
  Size size = const Size(1120, 760),
  AppTheme theme = AppTheme.mint,
  bool onboarded = true,
  List<StudyMode> modes = const [StudyMode.meaning],
  ScriptedCoach? coach,
  TestStorage? opened,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  late TestStorage storage;
  await tester.runAsync(() async {
    storage = opened ?? await TestStorage.create();
  });
  final services = TestServices(coach: coach);
  if (opened == null) {
    storage.controller.changeSettings((current) {
      return current.copyWith(
        theme: theme,
        onboarded: onboarded,
        lessonModes: modes,
      );
    });
  }
  await tester.pumpWidget(
    ShilaoApp(
      app: OpenedApp(
        controller: storage.controller,
        services: services.services,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return Launched(storage, services);
}

Finder tip(String message) {
  return find.byWidgetPredicate((widget) {
    return widget is Tooltip && widget.message == message;
  });
}

Future<void> close(WidgetTester tester, Launched app) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(app.storage.dispose);
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, HomeTab tab) async {
  await tester.tap(find.text(tab.title).first);
  await tester.pumpAndSettle();
}
