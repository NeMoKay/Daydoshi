import 'dart:math';

import 'package:shilao/domain/strokes.dart';
import 'package:shilao/domain/writing_exercise.dart';
import 'package:shilao/ui/lesson/writing_board.dart';
import 'package:shilao/ui/widgets/stroke_painting.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class Handwriting {
  const Handwriting(this.tester);

  final WidgetTester tester;

  WritingExercise get exercise {
    return tester.widget<WritingBoard>(find.byType(WritingBoard)).exercise;
  }

  Rect get _board {
    final area = tester.getRect(find.byType(WritingBoard));
    final size = min(area.width, area.height);
    return Rect.fromCenter(center: area.center, width: size, height: size);
  }

  Future<void> writeStroke({bool reversed = false, bool release = true}) {
    final median = exercise.shownCharacter.medians[exercise.strokeIndex];
    return draw(reversed ? median.reversed.toList() : median, release: release);
  }

  Future<void> draw(
    List<StrokePoint> line, {
    bool release = true,
    Duration pause = const Duration(milliseconds: 1800),
  }) async {
    final board = _board;
    final scale = StrokeScale(board.width);
    final points = [
      for (final point in line) board.topLeft + scale.toScreen(point),
    ];
    final gesture = await tester.startGesture(points.first);
    for (final point in points.skip(1)) {
      await gesture.moveTo(point);
      await tester.pump(const Duration(milliseconds: 16));
    }
    if (release) {
      await gesture.up();
      await tester.pump();
      await tester.pump(pause ~/ 2);
      await tester.pump(pause ~/ 2);
    }
  }

  Future<void> tapCorner() async {
    await tester.tapAt(_board.topLeft + const Offset(12, 12));
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> writeAll() async {
    var strokes = 0;
    while (!exercise.isComplete && strokes < 200) {
      await writeStroke();
      strokes += 1;
    }
  }
}
