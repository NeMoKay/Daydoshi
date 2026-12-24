import 'dart:io';
import 'dart:ui' as ui;

import 'package:shilao/app/opened_app.dart';
import 'package:shilao/domain/study_settings.dart';
import 'package:shilao/ui/shilao_app.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../test/support/app_fonts.dart';
import '../../test/support/test_services.dart';
import '../../test/support/test_storage.dart';
import 'screens_test.dart' as screens;

void main() {
  setUpAll(loadAppFonts);
  final hours = (Platform.environment['HOURS'] ?? '12').split(',');
  final width = double.parse(Platform.environment['W'] ?? '1160');
  final height = double.parse(Platform.environment['H'] ?? '720');
  final themes = (Platform.environment['THEMES'] ?? 'mint,daydoshi').split(',');

  for (final name in themes) {
    for (final hour in hours) {
      testWidgets('главный экран $name $hour', (tester) async {
        final theme = AppTheme.values.byName(name);
        debugDisableShadows = false;
        tester.view.devicePixelRatio = 1.5;
        tester.view.physicalSize = Size(width, height) * 1.5;
        addTearDown(tester.view.reset);
        late TestStorage storage;
        await tester.runAsync(() async {
          storage = await TestStorage.create(
            now: DateTime(2026, 12, 21, int.parse(hour)),
          );
        });
        final controller = storage.controller;
        controller.changeSettings((current) {
          return current.copyWith(theme: theme, onboarded: true);
        });
        screens.studyFor(storage, 3);
        controller.toggleFavourite(controller.topicLists(1)[6]);
        controller.toggleFavourite(controller.topicLists(1).first);
        await tester.pumpWidget(
          RepaintBoundary(
            key: const ValueKey('screen'),
            child: ShilaoApp(
              app: OpenedApp(
                controller: controller,
                services: TestServices().services,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> shot(String part) async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('screen')),
          );
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1.5);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final folder = Platform.environment['SCREENSHOTS']!;
            final file = File('$folder/look_${name}_${hour}_$part.png');
            await file.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
          });
        }

        await shot('top');
        await tester.drag(find.text('Избранное'), const Offset(0, -560));
        await tester.pumpAndSettle();
        await shot('bottom');
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(storage.dispose);
        debugDisableShadows = true;
      });
    }
  }
}
