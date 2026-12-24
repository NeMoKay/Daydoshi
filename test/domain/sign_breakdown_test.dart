import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/sign_studio.dart';
import 'package:shilao/domain/sign_breakdown.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;
  late SignStudio studio;

  setUpAll(() async {
    storage = await TestStorage.create();
    studio = storage.controller.signs;
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  SignBreakdown breakdownOf(String sign) {
    return studio.breakdownOf(sign)!;
  }

  test('у иероглифа видно, какая часть даёт смысл, а какая звук', () {
    final mother = breakdownOf('妈');
    expect(mother.parts.map((part) => part.sign), ['女', '马']);
    expect(mother.parts.map((part) => part.role), [
      PartRole.meaning,
      PartRole.sound,
    ]);
    expect(mother.parts.first.name, 'женщина');
    expect(mother.soundHint, 'Чтение подсказывает 马 mǎ');
    expect(mother.likeness, SoundLikeness.same);
  });

  test('у цельного знака частей нет', () {
    final one = breakdownOf('一');
    expect(one.hasParts, isFalse);
    expect(one.soundHint, isEmpty);
    expect(one.note, isNotEmpty);
  });

  test('в разборе учтены все черты и все части', () {
    final content = storage.storage.content;
    for (final sign in content.loadStrokeCharacters()) {
      final breakdown = studio.breakdownOf(sign);
      if (breakdown == null || !breakdown.hasParts) {
        continue;
      }
      final strokes = content.loadStrokes(sign)!;
      final places = breakdown.strokeParts.nonNulls.toSet();
      expect(breakdown.strokeParts.length, strokes.length, reason: sign);
      expect(breakdown.partOfStroke(strokes.length), isNull, reason: sign);
      expect(places, {
        for (var place = 0; place < breakdown.parts.length; place += 1) place,
      }, reason: sign);
      if (breakdown.parts.length == 1) {
        expect(breakdown.strokeParts, contains(null), reason: sign);
      }
    }
  });

  test('у частей в словах есть русские названия', () {
    final nameless = <String>{};
    var total = 0;
    for (final word in storage.controller.courseWords) {
      for (final breakdown in studio.breakdownsOf(word)) {
        for (final part in breakdown.parts) {
          total += 1;
          if (part.name.isEmpty) {
            nameless.add(part.sign);
          }
        }
      }
    }
    expect(total, greaterThan(3000));
    expect(nameless.length, lessThan(8), reason: nameless.join());
  });

  test('по части находятся все иероглифы с ней', () {
    final signs = studio.signsWith('讠').map((sample) => sample.sign).toList();
    expect(signs, containsAll(['说', '话', '语', '请', '谢']));
    final speak = studio.signsWith('讠').firstWhere((sample) {
      return sample.sign == '说';
    });
    expect(speak.reading, 'shuō');
    expect(speak.word.hanzi, '说');
    expect(studio.signsWith('?'), isEmpty);
  });

  test('чтение есть у каждого иероглифа из поиска рисованием', () {
    for (final sign in ['好', '肝', '绷']) {
      expect(studio.readingOf(sign), isNotEmpty);
      expect(studio.readingOf(sign), isNot(contains(',')));
    }
  });

  test('в слове повторяющийся иероглиф разбирается один раз', () {
    final mother = storage.controller.courseWord('妈妈')!;
    expect(studio.breakdownsOf(mother).map((one) => one.sign), ['妈']);
  });
}
