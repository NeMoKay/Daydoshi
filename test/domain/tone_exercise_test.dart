import 'package:shilao/domain/syllable.dart';
import 'package:shilao/domain/tone_exercise.dart';
import 'package:shilao/domain/toned_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

ToneExercise exercise(String hanzi, String pinyin) {
  final syllables = Syllable.split(pinyin, count: hanzi.length);
  return ToneExercise(
    syllables: syllables,
    spoken: Syllable.spoken(hanzi, syllables),
  );
}

void main() {
  List<String> pieces(String pinyin, {int? count}) {
    return [
      for (final piece in TonedText.split(pinyin, count: count))
        '${piece.text}|${piece.tone}',
    ];
  }

  test('ошибка в одном тоне считается, верный тон засчитывается', () {
    final tones = exercise('老师', 'lǎoshī');
    tones.choose(3);
    expect(tones.isComplete, isFalse);
    tones.choose(4);
    expect(tones.isComplete, isTrue);
    expect(tones.isRight(0), isTrue);
    expect(tones.isRight(1), isFalse);
    expect(tones.mistakes, 1);
    tones.choose(1);
    expect(tones.chosenAt(1), 4);
  });

  test('выбранный тон можно исправить, пока слово не закончено', () {
    final tones = exercise('老师', 'lǎoshī');
    tones.choose(1);
    tones.returnTo(0);
    expect(tones.index, 0);
    tones.choose(3);
    tones.choose(1);
    expect(tones.mistakes, 0);
    tones.returnTo(0);
    expect(tones.isComplete, isTrue);
  });

  test('у двух третьих тонов верны и запись, и звучание', () {
    for (final first in [2, 3]) {
      final tones = exercise('你好', 'nǐhǎo');
      expect(tones.changesInSpeech, isTrue);
      tones.choose(first);
      tones.choose(3);
      expect(tones.mistakes, 0);
    }
  });

  test('пиньинь раскрашивается по слогам и не теряет букв', () {
    expect(pieces('lǎoshī'), ['lǎo|3', 'shī|1']);
    expect(pieces("nǚ'ér"), ['nǚ|3', "'ér|2"]);
    expect(pieces('Tā shì.'), ['Tā|1', ' |null', 'shì|4', '.|null']);
    expect(pieces('hǎowánr'), ['hǎo|3', 'wánr|2']);
  });

  test('тоны определяются у каждого слова HSK', () async {
    final storage = await TestStorage.create();
    addTearDown(storage.dispose);
    final wrong = <String>[];
    for (final word in storage.storage.content.loadWords()) {
      final split = TonedText.split(word.pinyin, count: word.characters.length);
      final joined = split.map((piece) {
        return piece.text;
      }).join();
      final toned = split.any((piece) {
        return piece.tone != null;
      });
      if (!ToneExercise.isPossible(word) || !toned || joined != word.pinyin) {
        wrong.add('${word.hanzi} ${word.pinyin}');
      }
    }
    expect(wrong, isEmpty);
  });

  test('без знака тона стоят только служебные слова', () async {
    final storage = await TestStorage.create();
    addTearDown(storage.dispose);
    final unmarked = {
      for (final word in storage.storage.content.loadWords())
        if (ToneExercise.of(word).syllables.every((syllable) {
          return syllable.tone == Syllable.neutralTone;
        }))
          word.hanzi,
    };
    expect(unmarked, {
      '吧',
      '的',
      '了',
      '吗',
      '们',
      '呢',
      '啊',
      '地',
      '得',
      '过',
      '着',
      '子',
      '头',
    });
  });
}
