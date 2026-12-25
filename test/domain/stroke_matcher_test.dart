import 'package:shilao/domain/stroke_matcher.dart';
import 'package:shilao/domain/strokes.dart';
import 'package:shilao/domain/writing_exercise.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

List<StrokePoint> shifted(List<StrokePoint> points, double dx, double dy) {
  return [for (final point in points) StrokePoint(point.x + dx, point.y + dy)];
}

void writeAll(WritingExercise exercise) {
  while (!exercise.isStageComplete) {
    while (!exercise.isCharacterComplete) {
      final median = exercise.shownCharacter.medians[exercise.strokeIndex];
      expect(exercise.submit(median), StrokeVerdict.accepted);
    }
    exercise.nextCharacter();
  }
}

void main() {
  const matcher = StrokeMatcher();
  late TestStorage storage;
  late CharacterStrokes ben;

  CharacterStrokes strokesOf(String character) {
    return storage.storage.content.loadStrokes(character)!;
  }

  setUpAll(() async {
    storage = await TestStorage.create();
    ben = strokesOf('笨');
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  bool matches(List<StrokePoint> drawn, int strokeIndex) {
    return matcher.matches(
      drawn: drawn,
      character: ben,
      strokeIndex: strokeIndex,
      outlineVisible: true,
    );
  }

  test('для каждого иероглифа HSK есть черты, и точная обводка подходит', () {
    final signs = {
      for (final word in storage.storage.content.loadWords())
        ...word.characters,
    };
    expect(signs.length, 1740);
    for (final sign in signs) {
      final strokes = strokesOf(sign);
      expect(strokes.outlines.length, strokes.medians.length, reason: sign);
      for (var index = 0; index < strokes.length; index += 1) {
        expect(
          matcher.matches(
            drawn: strokes.medians[index],
            character: strokes,
            strokeIndex: index,
            outlineVisible: true,
          ),
          isTrue,
          reason: '$sign, черта ${index + 1}',
        );
      }
    }
  });

  test('неровная черта рядом с образцом засчитывается', () {
    expect(ben.length, 11);
    expect(matches(shifted(ben.medians[0], 40, -30), 0), isTrue);
    final line = ben.medians[6];
    expect(matches([line.first, line.last], 6), isTrue);
  });

  test('чужая, обратная и слишком короткая черты не засчитываются', () {
    expect(matches(ben.medians[7], 0), isFalse);
    expect(matches(ben.medians[6].reversed.toList(), 6), isFalse);
    final line = ben.medians[6];
    expect(
      matches([
        line.first,
        shifted([line.first], 20, 0).first,
      ], 6),
      isFalse,
    );
    expect(matches([line.first], 6), isFalse);
  });

  test('упрощённая проверка прощает черту без крючка и точку щелчком', () {
    const forgiving = StrokeMatcher.forgiving();
    final hooked = strokesOf('小');
    final median = hooked.medians[0];
    final lowest = median.reduce((left, right) {
      return left.y < right.y ? left : right;
    });
    bool accepts(StrokeMatcher matcher, List<StrokePoint> drawn, int index) {
      return matcher.matches(
        drawn: drawn,
        character: hooked,
        strokeIndex: index,
        outlineVisible: false,
      );
    }

    expect(accepts(forgiving, [median.first, lowest], 0), isTrue);
    expect(accepts(forgiving, [lowest, median.first], 0), isFalse);
    expect(accepts(forgiving, median, 1), isFalse);

    final dotted = strokesOf('点');
    final dot = dotted.medians[5];
    final middle = dot[dot.length ~/ 2];
    bool acceptsDot(StrokeMatcher matcher, StrokePoint point) {
      return matcher.matches(
        drawn: [point],
        character: dotted,
        strokeIndex: 5,
        outlineVisible: false,
      );
    }

    expect(acceptsDot(forgiving, middle), isTrue);
    expect(acceptsDot(matcher, middle), isFalse);
    expect(acceptsDot(forgiving, dotted.medians[0].first), isFalse);
  });

  test('слово пишется сначала по контуру, потом по памяти', () {
    final exercise = WritingExercise(
      characters: [ben, strokesOf('人')],
      startsWithOutline: true,
    );
    expect(exercise.showsOutline, isTrue);
    writeAll(exercise);
    expect(exercise.isComplete, isFalse);

    exercise.writeFromMemory();
    expect(exercise.showsOutline, isFalse);
    expect(exercise.shownCharacter.character, '笨');
    writeAll(exercise);
    expect(exercise.isComplete, isTrue);
    expect(exercise.mistakes, 0);
  });

  group('нажатие на поле', () {
    const corner = [StrokePoint(60, 60), StrokePoint(66, 64)];

    test('показывает только следующую черту и не считается ошибкой', () {
      final exercise = WritingExercise(
        characters: [ben],
        startsWithOutline: false,
      );
      expect(exercise.submit(corner), StrokeVerdict.hinted);
      expect(exercise.showsNextStroke, isTrue);
      expect(exercise.showsOutline, isFalse);
      expect(exercise.submit(ben.medians[0]), StrokeVerdict.accepted);
      expect(exercise.showsNextStroke, isFalse);
      expect(exercise.mistakes, 0);
    });

    test('второе подряд показывает весь иероглиф до его конца', () {
      final exercise = WritingExercise(
        characters: [ben, strokesOf('人')],
        startsWithOutline: false,
      );
      exercise
        ..submit(corner)
        ..submit(corner);
      expect(exercise.showsOutline, isTrue);
      for (final median in ben.medians) {
        expect(exercise.showsOutline, isTrue);
        expect(exercise.submit(median), StrokeVerdict.accepted);
      }
      exercise.nextCharacter();
      expect(exercise.showsOutline, isFalse);
      expect(exercise.showsNextStroke, isFalse);
      expect(exercise.mistakes, 0);
    });

    test('по месту точки ставит саму точку, если правила мягкие', () {
      final dotted = strokesOf('点');
      final exercise = WritingExercise(
        characters: [dotted],
        startsWithOutline: false,
        matcher: const StrokeMatcher.forgiving(),
      );
      for (final median in dotted.medians.take(5)) {
        exercise.submit(median);
      }
      expect(exercise.submit(corner), StrokeVerdict.hinted);
      final dot = dotted.medians[5];
      expect(exercise.submit([dot[dot.length ~/ 2]]), StrokeVerdict.accepted);
    });

    test('короткая, но настоящая линия остаётся чертой', () {
      final exercise = WritingExercise(
        characters: [ben],
        startsWithOutline: false,
      );
      const short = [StrokePoint(60, 60), StrokePoint(120, 60)];
      expect(exercise.submit(short), StrokeVerdict.rejected);
      expect(exercise.mistakes, 1);
    });
  });

  test('после трёх промахов показывается нужная черта', () {
    final exercise = WritingExercise(
      characters: [ben],
      startsWithOutline: false,
    );
    for (var attempt = 0; attempt < 3; attempt += 1) {
      expect(exercise.showsNextStroke, isFalse);
      exercise.submit(ben.medians[7]);
    }
    expect(exercise.showsNextStroke, isTrue);
    expect(exercise.submit(ben.medians[0]), StrokeVerdict.accepted);
    expect(exercise.showsNextStroke, isFalse);
  });
}
