import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/sign_finder.dart';
import 'package:shilao/domain/strokes.dart';

import '../support/test_storage.dart';

typedef Drawing = List<List<StrokePoint>>;

const int _everyTenth = 10;

double _spread(Random random, double size) {
  return (random.nextDouble() + random.nextDouble() - 1) * size;
}

Drawing _wobbly(Drawing strokes, Random random) {
  final width = 0.85 + random.nextDouble() * 0.3;
  return [for (final stroke in strokes) _movedStroke(stroke, random, width)];
}

List<StrokePoint> _movedStroke(
  List<StrokePoint> stroke,
  Random random,
  double width,
) {
  final dx = _spread(random, 75);
  final dy = _spread(random, 75);
  return [
    for (final point in stroke)
      StrokePoint(
        (point.x + dx + _spread(random, 14)) * width,
        point.y + dy + _spread(random, 14),
      ),
  ];
}

void main() {
  late TestStorage storage;
  late SignFinder finder;
  final signs = <String, Drawing>{};

  setUpAll(() async {
    storage = await TestStorage.create();
    final content = storage.storage.content;
    finder = SignFinder(content.loadSignShapes());
    for (final (index, sign) in content.loadStrokeCharacters().indexed) {
      if (index % _everyTenth == 0) {
        signs[sign] = content.loadStrokes(sign)!.medians;
      }
    }
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  double shareFound(int places, Drawing Function(Drawing, Random) change) {
    final random = Random(3);
    final found = signs.entries.where((entry) {
      final results = finder.find(change(entry.value, random));
      return results.take(places).contains(entry.key);
    });
    return found.length / signs.length;
  }

  test('точный рисунок находится первым', () {
    expect(signs.length, greaterThan(300));
    expect(
      shareFound(1, (strokes, _) {
        return strokes;
      }),
      1,
    );
  });

  test('неровный рисунок находится среди первых пяти', () {
    expect(shareFound(5, _wobbly), greaterThan(0.99));
    expect(shareFound(1, _wobbly), greaterThan(0.95));
  });

  test('порядок и направление черт не важны', () {
    expect(
      shareFound(SignFinder.resultLimit, (strokes, random) {
        return _wobbly(strokes, random)..shuffle(random);
      }),
      greaterThan(0.97),
    );
    expect(
      shareFound(5, (strokes, random) {
        return [
          for (final stroke in _wobbly(strokes, random))
            random.nextInt(4) == 0 ? stroke.reversed.toList() : stroke,
        ];
      }),
      greaterThan(0.95),
    );
  });

  test('одну черту можно забыть', () {
    expect(
      shareFound(SignFinder.resultLimit, (strokes, random) {
        if (strokes.length < 4) {
          return strokes;
        }
        return _wobbly(strokes, random)
          ..removeAt(random.nextInt(strokes.length));
      }),
      greaterThan(0.95),
    );
  });

  test('размер и место рисунка не важны', () {
    expect(
      shareFound(1, (strokes, _) {
        return [
          for (final stroke in strokes)
            [
              for (final point in stroke)
                StrokePoint(point.x * 0.3 + 500, point.y * 0.3 - 80),
            ],
        ];
      }),
      1,
    );
  });

  test('пустой рисунок и точка ничего не ломают', () {
    expect(finder.find(const []), isEmpty);
    expect(finder.find(const [[]]), isEmpty);
    expect(
      finder.find(const [
        [StrokePoint(10, 10)],
      ]),
      isNotEmpty,
    );
  });
}
