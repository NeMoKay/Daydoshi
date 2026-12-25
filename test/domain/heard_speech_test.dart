import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/heard_speech.dart';
import 'package:shilao/domain/syllable.dart';

void main() {
  HeardSpeech speech(String pinyin) {
    final phones = <String>[];
    for (final word in pinyin.split(' ')) {
      final syllable = Syllable.split(word).single;
      if (syllable.initial.isNotEmpty) {
        phones.add(syllable.initial);
      }
      phones.add(syllable.markedFinale);
    }
    return HeardSpeech.fromPhones(phones, [
      for (var index = 0; index < phones.length; index += 1) index * 0.1,
    ]);
  }

  List<Syllable> expected(String pinyin) {
    return [for (final word in pinyin.split(' ')) Syllable.split(word).single];
  }

  test('звуки собираются в слоги, и каждый помнит своё начало', () {
    final heard = speech('wǒ ài nǐ');
    expect(heard.syllables.map((one) => one.syllable.text), ['wǒ', 'ài', 'nǐ']);
    expect(heard.syllables.map((one) => one.start), [
      0,
      0.2,
      closeTo(0.3, 1e-9),
    ]);
    expect(heard.before(0), isNull);
    expect(heard.before(1)?.text, 'wǒ');
    expect(heard.after(2), isNull);
    expect(heard.startOf(-1), 0);
    expect(heard.startOf(3), isNull);
  });

  test('сказанное ложится на ожидаемое слог за слогом', () {
    expect(speech('wǒ hěn hǎo').match(expected('wǒ hěn hǎo')), [0, 1, 2]);
    expect(speech('wǒ hèn cǎo').match(expected('wǒ hěn hǎo')), [0, 1, 2]);
  });

  test('пропущенный слог остаётся без пары, лишний не мешает', () {
    expect(
      speech('jīn tiān qì hǎo').match(expected('jīn tiān tiān qì hǎo')),
      hasLength(5),
    );
    expect(speech('wǒ hǎo ma').match(expected('wǒ hěn hǎo ma')), [
      0,
      null,
      1,
      2,
    ]);
    expect(speech('wǒ wǒ hěn hǎo').match(expected('wǒ hěn hǎo')), [1, 2, 3]);
  });

  test('чужая фраза и тишина не засчитываются', () {
    final phrase = expected('jīn tiān shì xīng qī yī');
    expect(speech('wǒ mǎi le bēi chá').match(phrase), isNull);
    expect(const HeardSpeech([]).match(phrase), isNull);
  });
}
