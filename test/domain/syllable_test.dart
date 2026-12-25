import 'package:shilao/domain/pronunciation.dart';
import 'package:shilao/domain/syllable.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

void main() {
  List<String> split(String pinyin, {int? count}) {
    return [
      for (final syllable in Syllable.split(pinyin, count: count))
        '${syllable.initial}|${syllable.finale}|${syllable.tone}',
    ];
  }

  test('пиньинь делится на слоги', () {
    expect(split('nǐhǎo'), ['n|i|3', 'h|ao|3']);
    expect(split('piàoliang'), ['p|iao|4', 'l|iang|5']);
    expect(split("nǚ'ér"), ['n|ü|3', '|er|2']);
    expect(split("fāng'àn"), ['f|ang|1', '|an|4']);
    expect(split('fāngàn', count: 2), ['f|an|1', 'g|an|4']);
    expect(split('yīdiǎnr'), ['y|i|1', 'd|ian|3']);
    expect(split('shēngrì'), ['sh|eng|1', 'r|i|4']);
  });

  test('согласная внутри слова начинает следующий слог', () {
    expect(split('kěnéng', count: 2), ['k|e|3', 'n|eng|2']);
    expect(split('qùnián', count: 2), ['q|u|4', 'n|ian|2']);
    expect(split('fànguǎn'), ['f|an|4', 'g|uan|3']);
    expect(split('gèrén'), ['g|e|4', 'r|en|2']);
    expect(split('qǐé', count: 2), ['q|i|3', '|e|2']);
    expect(split('sānxīnèryì', count: 4), [
      's|an|1',
      'x|in|1',
      '|er|4',
      'y|i|4',
    ]);
  });

  test('儿 на конце слова остаётся в том же слоге', () {
    expect(split('nánháir', count: 3), ['n|an|2', 'h|ai|2']);
    expect(split('bùyíhuìr', count: 4), ['b|u|4', 'y|i|2', 'h|ui|4']);
    expect(split('yǒukòngr', count: 3), ['y|ou|3', 'k|ong|4']);
    expect(split("nǚ'ér", count: 2), ['n|ü|3', '|er|2']);
  });

  test('слоги собираются обратно в тот же пиньинь', () {
    for (final reading in ['liú', 'guì', 'lüè', 'xiǎo', 'zuǒ', 'yún']) {
      expect(Syllable.split(reading).single.text, reading);
    }
  });

  test('у каждого слова HSK столько слогов, сколько иероглифов', () async {
    final storage = await TestStorage.create();
    addTearDown(storage.dispose);
    final wrong = <String>[];
    for (final word in storage.storage.content.loadWords()) {
      final count = word.characters.length;
      final syllables = Syllable.split(word.pinyin, count: count);
      final erhua = word.hanzi.endsWith('儿') && syllables.length == count - 1;
      if (syllables.length != count && !erhua) {
        wrong.add('${word.hanzi} ${word.pinyin} $syllables');
      }
    }
    expect(wrong, isEmpty);
  });

  test('два третьих тона и 不 меняются в речи', () {
    List<int> tones(String hanzi, String pinyin) {
      final spoken = Syllable.spoken(hanzi, Syllable.split(pinyin));
      return [for (final syllable in spoken) syllable.tone];
    }

    expect(tones('你好', 'nǐhǎo'), [2, 3]);
    expect(tones('不是', 'bùshì'), [2, 4]);
    expect(tones('不好', 'bùhǎo'), [4, 3]);
  });

  test('в 你好, 不错 и 一共 верны и словарный тон, и звучащий', () {
    PronunciationReport report(String hanzi, String pinyin, String heard) {
      final written = Syllable.split(pinyin);
      final expected = Syllable.spoken(hanzi, written);
      final syllables = Syllable.split(heard);
      return PronunciationReport([
        for (var index = 0; index < expected.length; index += 1)
          SyllableScore(expected: expected[index], heard: syllables[index]),
      ]);
    }

    expect(report('你好', 'nǐhǎo', 'nǐhǎo').tone, 100);
    expect(report('你好', 'nǐhǎo', 'níhǎo').tone, 100);
    expect(report('你好', 'nǐhǎo', 'nìhǎo').tone, lessThan(100));
    expect(report('不错', 'búcuò', 'bùcuò').tone, 100);
    expect(report('一共', 'yígòng', 'yīgòng').tone, 100);
    expect(report('一共', 'yígòng', 'yǐgòng').tone, lessThan(100));
    expect(report('没有', 'méiyǒu', 'měiyǒu').tone, lessThan(100));
  });

  test('оценка снижается за тон и за звук и объясняет ошибку', () {
    final expected = Syllable.split('chēxiāng');
    PronunciationReport report(String heard) {
      final syllables = Syllable.split(heard);
      return PronunciationReport([
        for (var index = 0; index < expected.length; index += 1)
          SyllableScore(expected: expected[index], heard: syllables[index]),
      ]);
    }

    expect(report('chēxiāng').total, 100);
    expect(report('chēxiāng').advice, isEmpty);

    final wrongTone = report('chēxiàng');
    expect(wrongTone.sound, 100);
    expect(wrongTone.tone, 60);
    expect(wrongTone.advice.single, contains('четвёртый тон'));

    final wrongSound = report('cēxiāng');
    expect(wrongSound.tone, 100);
    expect(wrongSound.sound, 85);
    expect(wrongSound.advice.single, contains('«c»'));
  });
}
