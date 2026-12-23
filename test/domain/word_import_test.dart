import 'package:daydoshi/domain/word_import.dart';
import 'package:daydoshi/domain/word_segmenter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('понимает слова с пиньинем, переводом и без них', () {
    final lines = WordImport.parse('''
船长 chuánzhǎng капитан корабля
宝藏 [bǎozàng] — сокровище
海; море
1. 草帽 - соломенная шляпа
你好，朋友
просто заметка
''');
    expect(
      [for (final line in lines) '${line.hanzi}|${line.pinyin}|${line.gloss}'],
      [
        '船长|chuánzhǎng|капитан корабля',
        '宝藏|bǎozàng|сокровище',
        '海||море',
        '草帽||соломенная шляпа',
        '你好||',
        '朋友||',
      ],
    );
  });

  test('повторы из текста не попадают в список дважды', () {
    expect(WordImport.parse('海\n海 море').length, 1);
  });

  test('предложение делится на известные слова', () {
    final segmenter = WordSegmenter(['今天', '天气', '很', '好']);
    expect(segmenter.split('今天天气很好。'), ['今天', '天气', '很', '好', '。']);
  });
}
