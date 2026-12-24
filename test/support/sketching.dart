import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/strokes.dart';
import 'package:shilao/ui/widgets/sign_sketch.dart';
import 'package:shilao/ui/widgets/stroke_painting.dart';

Future<void> sketch(
  WidgetTester tester,
  List<List<StrokePoint>> strokes,
) async {
  final area = tester.getRect(find.byType(SignSketch));
  final size = min(area.width, area.height);
  final board = Rect.fromCenter(center: area.center, width: size, height: size);
  final scale = StrokeScale(size);
  for (final stroke in strokes) {
    final points = [
      for (final point in stroke) board.topLeft + scale.toScreen(point),
    ];
    final gesture = await tester.startGesture(points.first);
    for (final point in points.skip(1)) {
      await gesture.moveTo(point);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pump();
  }
}
