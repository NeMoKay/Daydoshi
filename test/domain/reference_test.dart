import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/services.dart';
import 'package:shilao/domain/analysis/grammar_points.dart';
import 'package:shilao/domain/basics.dart';
import 'package:shilao/domain/pinyin_table.dart';
import 'package:shilao/domain/syllable.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;

  setUpAll(() async {
    storage = await TestStorage.create();
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  test('у слов и иероглифов из основ есть озвучка и черты', () {
    final controller = storage.controller;
    for (final lesson in basicsLessons) {
      for (final block in lesson.blocks) {
        if (block is LessonWords) {
          for (final hanzi in block.words) {
            final word = controller.courseWord(hanzi);
            expect(word, isNotNull, reason: hanzi);
            final file = File(SpeechAssets.word(word!)!);
            expect(file.existsSync(), isTrue, reason: hanzi);
          }
        }
        if (block is LessonStrokes) {
          for (final character in block.characters.split('')) {
            expect(
              controller.strokesFor(character),
              isNotNull,
              reason: character,
            );
          }
        }
      }
    }
  });

  test('в таблице пиньиня слово звучит с тоном своей клетки', () {
    final table = PinyinTable(storage.controller.courseWords);
    var cells = 0;
    for (final initial in PinyinTable.groups.expand((group) {
      return group;
    })) {
      final rows = table.rowsOf(initial);
      expect(rows, isNotEmpty, reason: initial);
      for (final row in rows) {
        for (final entry in row.words.entries) {
          final word = entry.value;
          final syllables = Syllable.spoken(
            word.hanzi,
            Syllable.split(word.pinyin, count: word.characters.length),
          );
          expect(
            syllables.any((syllable) {
              return syllable.plain == row.plain && syllable.tone == entry.key;
            }),
            isTrue,
            reason: '${row.plain}${entry.key} ${word.hanzi}',
          );
          cells += 1;
        }
      }
    }
    expect(cells, greaterThan(600));
  });

  test('у каждого правила есть пример из озвученных', () {
    final guide = storage.controller.texts.guide;
    final without = [
      for (final point in grammarPoints)
        if (guide.examplesOf(point).isEmpty) point.id,
    ];
    expect(without, isEmpty);
    for (final point in grammarPoints) {
      for (final example in guide.examplesOf(point)) {
        final file = File(SpeechAssets.example(example));
        expect(file.existsSync(), isTrue, reason: example.chinese);
        expect(example.translation, matches('[а-яё]'));
      }
    }
  });
}
