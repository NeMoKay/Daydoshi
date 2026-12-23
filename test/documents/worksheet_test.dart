import 'dart:io';

import 'package:daydoshi/documents/worksheet.dart';
import 'package:daydoshi/domain/syllable.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

void main() {
  test('прописи собираются для всего уровня и для одного слова', () async {
    final storage = await TestStorage.create();
    addTearDown(storage.dispose);
    final font = await FileAssets().load(
      'assets/fonts/DaydoshiSans-Regular.ttf',
    );
    Future<List<int>> build(int count) {
      final words = storage.controller.levelList(1).words.take(count);
      return Worksheet(
        title: 'Слова HSK 1',
        rowsPerWord: 2,
        textFont: font,
        words: [
          for (final word in words)
            WorksheetWord(
              readings: [
                for (final syllable in Syllable.split(word.pinyin))
                  syllable.text,
              ],
              gloss: word.gloss,
              characters: storage.controller.strokesOf(word),
            ),
        ],
      ).build();
    }

    final single = await build(1);
    final level = await build(300);
    expect(String.fromCharCodes(single.take(5)), '%PDF-');
    expect(level.length, greaterThan(single.length));
    final folder = Platform.environment['SCREENSHOTS'];
    if (folder != null) {
      await File('$folder/worksheet.pdf').writeAsBytes(await build(24));
    }
  });
}
