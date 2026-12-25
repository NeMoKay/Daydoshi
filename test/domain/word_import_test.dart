import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/typed_pinyin.dart';
import 'package:shilao/domain/word_import.dart';

void main() {
  List<String> read(String text) {
    return [
      for (final line in WordImport.parse(text))
        '${line.hanzi}|${line.pinyin}|${line.gloss}|${line.foreignGloss}',
    ];
  }

  test('понимает слова с пиньинем, переводом и без них', () {
    expect(
      read('''
船长 chuánzhǎng капитан корабля
宝藏 [bǎozàng] — сокровище
海; море
1. 草帽 - соломенная шляпа
2) любить — 爱
你好，朋友
吗 ma вопросительная частица
просто заметка
'''),
      [
        '船长|chuánzhǎng|капитан корабля|',
        '宝藏|bǎozàng|сокровище|',
        '海||море|',
        '草帽||соломенная шляпа|',
        '爱||любить|',
        '你好|||',
        '朋友|||',
        '吗|ma|вопросительная частица|',
      ],
    );
  });

  test('повторы из текста не попадают в список дважды', () {
    expect(WordImport.parse('海\n海 море').length, 1);
    expect(read('长 cháng длинный\n长 zhǎng расти'), hasLength(2));
  });

  test('Anki: заголовки, теги, звуки и кавычки не попадают в слова', () {
    expect(
      read(
        '#separator:tab\n'
        '#html:true\n'
        '#guid column:1\n'
        '#notetype column:2\n'
        '#deck column:3\n'
        '#tags column:8\n'
        'k7!x\tКитайский\tКолода::Любовь\t爱\t愛\t<span class="tone4">ài</span>'
        '\t<div>любить</div><div>обожать</div>\tглагол hsk1\n'
        'p2#d\tКитайский\tКолода::Любовь\t<b>你好</b>&nbsp;[sound:nihao.mp3]\t'
        '你好\tnǐ hǎo\t"привет; ""здравствуйте""\nпри встрече"\tчастое\n'
        '# заметка\n',
      ),
      [
        '爱|ài|любить; обожать|',
        '你好|nǐ hǎo|привет; "здравствуйте"; при встрече|',
      ],
    );
  });

  test('Anki: пиньинь над иероглифами и примеры после перевода', () {
    expect(
      read(
        '喜[xǐ] 欢[huan]\tнравиться\t我喜[xǐ]欢[huan]茶[chá]\tЯ люблю чай\n'
        'любить\t爱\t我爱你\tЯ люблю тебя\n'
        'Глагол\t来\t來\tlái\tприходить\tСлужебное\n'
        '{{c1::书::что это?}}\tкнига',
      ),
      ['喜欢|xǐ huan|нравиться|', '爱||любить|', '来|lái|приходить|', '书||книга|'],
    );
  });

  test('Quizlet: любой порядок сторон и любые разделители', () {
    const expected = ['爱|ài|любить|', '你好||привет|'];
    expect(read('爱\tài - любить\n你好\tпривет'), expected);
    expect(read('любить\t爱 (ài)\nпривет\t你好'), expected);
    expect(read('爱,ài любить;你好,привет'), expected);
    expect(read('"爱","ài любить"\r\n"你好","привет"'), expected);
  });

  test('Pleco: разделы, традиционные формы и тоны цифрами', () {
    expect(
      read(
        '\ufeff// HSK 1\n'
        '爱[愛]\tai4\tverb love; be fond of 我爱你 Wǒ ài nǐ I love you\n'
        '//HSK 2/Еда\n'
        '女儿[女兒]\tnu:3\'er2\tдочь\n'
        '结婚[結婚]\tjie2//hun1\tжениться\n'
        '西安\tXi1an1\tСиань\n'
        '一会儿\tyi1hui4r5\t\ue000скоро\ueab1через минуту\n',
      ),
      [
        '爱|ài||verb love; be fond of',
        '女儿|nǚ’ér|дочь|',
        '结婚|jiéhūn|жениться|',
        '西安|Xī’ān|Сиань|',
        '一会儿|yīhuìr|скоро; через минуту|',
      ],
    );
  });

  test('таблица из одних иероглифов читается как слова', () {
    expect(read('一\t二\t三'), ['一|||', '二|||', '三|||']);
    expect(read('汉字\t拼音\tперевод\n爱\tài\tлюбить'), ['爱|ài|любить|']);
    expect(read('你好，朋友！\tnǐ hǎo\tпривет, друг'), ['你好|||', '朋友|||']);
  });

  test('найденное можно записать строками и прочитать снова', () {
    const text =
        '爱[愛]\tai4\tverb love\n你好\tnǐ hǎo\tпривет, друг\n海\n'
        '西安\tXi1an1\tГород; столица: 14 династий - много';
    final lines = WordImport.parse(text);
    final again = WordImport.parse(lines.join('\n'));
    expect(again.map((line) => '$line'), lines.map((line) => '$line'));
  });

  test('длинная словарная статья обрезается по слову', () {
    final article = List.filled(60, 'значение').join(', ');
    final gloss = WordImport.parse('爱\tài\t$article').single.gloss;
    expect(gloss.length, lessThanOrEqualTo(120));
    expect(gloss, endsWith('значение…'));
  });

  test('пиньинь узнаётся в любом написании', () {
    String? typed(String text, String hanzi) {
      return TypedPinyin.read(text, hanzi);
    }

    expect(typed('ni3hao3', '你好'), 'nǐhǎo');
    expect(typed('nv3 ren2', '女人'), 'nǚ rén');
    expect(typed('nǐ hăo', '你好'), 'nǐ hǎo');
    expect(typed('ha\u030co', '好'), 'hǎo');
    expect(typed("nǚ'ér", '女儿'), 'nǚ’ér');
    expect(typed('na4r5', '那儿'), 'nàr');
    expect(typed('xie4xie5', '谢谢'), 'xièxie');
    expect(typed('cháng, zhǎng', '长'), 'cháng');
    expect(typed('Běijīng', '北京'), 'Běijīng');
    expect(typed('HSK1', '爱'), isNull);
    expect(typed('love', '爱'), isNull);
    expect(typed('nǐ hǎo', '爱'), isNull);
    expect(typed('', '爱'), isNull);
  });
}
