import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/analysis/pasted_text.dart';

void main() {
  test('текст делится на предложения без номеров и пробелов', () {
    final sentences = PastedText.parse('1. 我 是 学生。 你呢？\n2) 他很好!');
    expect(
      sentences.map((sentence) {
        return sentence.chinese;
      }),
      ['我是学生。', '你呢？', '他很好！'],
    );
  });

  test('кавычки и знаки в конце не теряются', () {
    String read(String text) {
      return PastedText.parse(text).single.chinese;
    }

    expect(read('它只会说"喵"！'), '它只会说“喵”！');
    expect(read('他说:"你好!"'), '他说：“你好！”');
    expect(read('他说«好»'), '他说“好”');
    final note = PastedText.parse('我去学校。"Я иду в школу."').single;
    expect(note.chinese, '我去学校。');
    expect(note.translation, contains('Я иду в школу.'));
  });

  test('пиньинь пропускается, перевод достаётся своему предложению', () {
    final sentences = PastedText.parse(
      '1. 我喜欢喝茶。\nWǒ xǐhuan hē chá.\nЯ люблю пить чай.\n\n'
      '2. 今天很冷。\nJīntiān hěn lěng.\nПеревод: Сегодня холодно.',
    );
    expect(sentences, hasLength(2));
    expect(sentences.first.chinese, '我喜欢喝茶。');
    expect(sentences.first.translation, 'Я люблю пить чай.');
    expect(sentences.last.translation, 'Сегодня холодно.');
  });

  test('пиньинь и перевод в одной строке с предложением', () {
    final sentence = PastedText.parse(
      '**3. 我去学校。** (Wǒ qù xuéxiào.) — Я иду в школу.',
    ).single;
    expect(sentence.chinese, '我去学校。');
    expect(sentence.translation, 'Я иду в школу.');
  });

  test('переводы отдельным списком находятся по номеру', () {
    final sentences = PastedText.parse(
      '1. 我去学校。\n2. 他在家。\n\n1. Я иду в школу.\n2. Он дома.',
    );
    expect(
      sentences.map((sentence) {
        return sentence.translation;
      }),
      ['Я иду в школу.', 'Он дома.'],
    );
  });

  test('без китайского текста предложений нет', () {
    expect(PastedText.parse('Привет, как дела?\nnǐ hǎo'), isEmpty);
    expect(PastedText.parse(''), isEmpty);
  });
}
