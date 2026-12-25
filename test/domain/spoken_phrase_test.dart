import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/spoken_phrase.dart';

void main() {
  test('у каждого иероглифа своё чтение, знаки препинания рядом', () {
    final phrase = SpokenPhrase.read(
      '他说：“你好，我很忙。”',
      'Tā shuō: “Nǐ hǎo, wǒ hěn máng.”',
    )!;
    expect(phrase.signs.map((sign) => sign.text).join(), '他说你好我很忙');
    expect(phrase.signs[1].closing, '：');
    expect(phrase.signs[2].opening, '“');
    expect(phrase.signs[3].closing, '，');
    expect(phrase.signs.last.closing, '。”');
    expect(phrase.clauses, [
      [0, 1],
      [2, 3],
      [4, 5, 6],
    ]);
  });

  test('два третьих тона рядом звучат иначе, чем пишутся', () {
    final phrase = SpokenPhrase.read('你好！', 'Nǐ hǎo!')!;
    expect(phrase.signs.first.written.tone, 3);
    expect(phrase.signs.first.spoken.tone, 2);
    expect(phrase.spoken.map((syllable) => syllable.tone), [2, 3]);
  });

  test('儿 на конце не считается отдельным слогом', () {
    final phrase = SpokenPhrase.read('你坐在这儿吧。', 'Nǐ zuò zài zhèr ba.')!;
    expect(phrase.signs.map((sign) => sign.text), ['你', '坐', '在', '这儿', '吧']);
    final son = SpokenPhrase.read('我儿子', 'wǒ érzi')!;
    expect(son.signs.map((sign) => sign.text), ['我', '儿', '子']);
  });

  test('если чтение не подходит к иероглифам, фразы нет', () {
    expect(SpokenPhrase.read('你好', 'nǐ'), isNull);
    expect(SpokenPhrase.read('你', 'nǐ hǎo'), isNull);
    expect(SpokenPhrase.read('你好', ''), isNull);
    expect(SpokenPhrase.read('', ''), isNull);
  });

  test('иностранное слово и цифры показываются, но не оцениваются', () {
    final phrase = SpokenPhrase.read('我用 Word。', 'Wǒ yòng Word.')!;
    expect(phrase.signs.map((sign) => sign.text), ['我', '用']);
    expect(phrase.signs.last.closing, 'Word。');
    final numbers = SpokenPhrase.read('我有3本书。', 'Wǒ yǒu 3 běn shū.')!;
    expect(numbers.signs[1].closing, '3');
    expect(numbers.signs, hasLength(4));
  });
}
