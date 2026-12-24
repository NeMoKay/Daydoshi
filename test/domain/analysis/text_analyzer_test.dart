import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/app/text_studio.dart';
import 'package:shilao/domain/analysis/grammar_points.dart';
import 'package:shilao/domain/analysis/grammar_reasons.dart';
import 'package:shilao/domain/analysis/sentence.dart';
import 'package:shilao/domain/analysis/sentence_guide.dart';

import '../../support/test_storage.dart';

void main() {
  late TestStorage storage;
  late TextStudio texts;

  setUpAll(() async {
    storage = await TestStorage.create();
    texts = storage.controller.texts;
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  Sentence read(String chinese) {
    return texts.readPasted(chinese).single;
  }

  List<String> pointsOf(String chinese) {
    return texts.guide.pointsIn(read(chinese)).map((point) {
      return point.id;
    }).toList();
  }

  WordNote noteOf(String chinese, String word) {
    return texts.guide.wordNotes(read(chinese)).firstWhere((note) {
      return note.part.text == word;
    });
  }

  String roleOf(String chinese, String word) {
    return noteOf(chinese, word).role.title;
  }

  List<String> orderOf(String chinese) {
    return texts.guide.orderOf(read(chinese)).steps.map((step) {
      return '${step.title}: ${step.text}';
    }).toList();
  }

  test('предложение делится на слова, собирается обратно и с пробелами', () {
    final sentence = read('我昨天买的书很有意思。');
    expect(sentence.chinese, '我昨天买的书很有意思。');
    expect(sentence.spaced, '我 昨天 买 的 书 很 有意思。');
  });

  test('тон меняется у 不 и 一', () {
    expect(read('我不去。').pinyin, 'Wǒ bú qù.');
    expect(read('我不吃。').pinyin, 'Wǒ bù chī.');
    expect(read('一个人看一本书。').pinyin, 'Yí gè rén kàn yì běn shū.');
    expect(read('这是我第一次来中国。').pinyin, contains('dì yī cì'));
  });

  test('чтение зависит от соседних слов', () {
    expect(read('我得马上出发了。').pinyin, contains('děi mǎshàng'));
    expect(read('他说得很好。').pinyin, contains('shuō de hěn'));
    expect(read('他慢慢地走。').pinyin, contains('mànmàn de zǒu'));
    expect(read('明天还他钱。').pinyin, contains('huán tā'));
    expect(read('他还没来。').pinyin, contains('hái méi'));
    expect(read('这条路很长。').pinyin, contains('hěn cháng'));
    expect(read('我睡不着。').pinyin, contains('zháo'));
  });

  test('пиньинь совпадает с проверенными примерами', () {
    final letters = RegExp('[^a-zāáǎàēéěèīíǐìōóǒòūúǔùüǖǘǚǜǹń]');
    String plain(String pinyin) {
      return pinyin
          .toLowerCase()
          .replaceAll(letters, '')
          .replaceAll('gè', 'ge');
    }

    var different = 0;
    final words = storage.storage.content.loadWords();
    for (final word in words) {
      final mine = texts.readPasted(word.exampleChinese).map((sentence) {
        return sentence.pinyin;
      }).join();
      if (plain(mine) != plain(word.examplePinyin)) {
        different += 1;
      }
    }
    expect(words, hasLength(4413));
    expect(different, lessThan(100));
  });

  test('конструкции узнаются', () {
    expect(pointsOf('我把钥匙忘在家里了。'), containsAll(['ba', 'place_after_verb']));
    expect(pointsOf('他的词典被小狗咬坏了。'), contains('bei'));
    expect(pointsOf('如果下雨，我们就不去公园了。'), contains('if'));
    expect(pointsOf('他比我大两岁。'), contains('compare'));
    expect(pointsOf('他说得很好。'), contains('degree'));
    expect(pointsOf('我看不懂这个字。'), contains('potential'));
    expect(pointsOf('妈妈正在做饭。'), contains('in_progress'));
    expect(pointsOf('我爸爸在医院工作。'), contains('place_before_verb'));
    expect(pointsOf('桌子上有一本书。'), containsAll(['exists', 'measure']));
    expect(pointsOf('你喝茶还是喝咖啡？'), contains('or_question'));
    expect(pointsOf('你想吃什么？'), contains('question_word'));
    expect(pointsOf('你去不去？'), contains('a_not_a'));
  });

  test('похожие, но другие слова не принимаются за конструкцию', () {
    expect(pointsOf('两个星期很快过去了。'), isNot(contains('soon')));
    expect(pointsOf('这对母女长得很像。'), isNot(contains('towards')));
    expect(pointsOf('我爸爸在医院工作。'), isNot(contains('located')));
  });

  test('роль слова зависит от места', () {
    expect(roleOf('我把钥匙忘在家里了。', '钥匙'), 'прямое дополнение');
    expect(roleOf('我住在北京。', '在'), 'дополнительный элемент места');
    expect(roleOf('我在家学习。', '在'), 'обстоятельство места');
    expect(roleOf('我买了一个包。', '包'), 'дополнение');
    expect(roleOf('你想吃什么？', '什么'), 'дополнение');
    expect(roleOf('我看不懂这个字。', '懂'), contains('возможности'));
    expect(roleOf('他高兴地笑了。', '高兴'), 'обстоятельство образа действия');
    expect(roleOf('老师让我们写字。', '我们'), contains('подлежащее сразу'));
  });

  test('часть речи зависит от соседних слов', () {
    expect(noteOf('我在家学习。', '在').partOfSpeech, 'предлог');
    expect(noteOf('他在学习。', '在').partOfSpeech, 'наречие');
    expect(noteOf('他在家。', '在').partOfSpeech, 'глагол');
    expect(noteOf('他想找一个好工作。', '工作').partOfSpeech, 'существительное');
    expect(noteOf('他在医院工作。', '工作').partOfSpeech, 'глагол');
    expect(noteOf('桌子上有一本书。', '本').partOfSpeech, 'счётное слово');
    expect(noteOf('你对我很好。', '对').partOfSpeech, 'предлог');
  });

  test('порядок слов показан по шагам и объяснён', () {
    expect(orderOf('我昨天买的书很有意思。'), ['кто или что: 我昨天买的书', 'какой: 很有意思']);
    expect(orderOf('他今天早上八点坐地铁去学校。'), [
      'кто или что: 他',
      'когда: 今天早上八点',
      'что делает: 坐',
      'что: 地铁',
      'что делает ещё: 去',
      'куда: 学校',
    ]);
    expect(orderOf('桌子上有一台电脑、两篇文章和一份报纸。').last, contains('电脑、两篇文章和'));
    final reasons = texts.guide.orderOf(read('我在家学习。')).reasons;
    expect(reasons.first, contains('在家 стоит до 学习'));
  });

  test('шаги порядка собираются обратно в предложение', () {
    final marks = RegExp(r'[^\p{Script=Han}0-9A-Za-z]', unicode: true);
    for (final story in storage.storage.content.loadStories()) {
      for (final line in story.lines) {
        for (final sentence in texts.readPasted(line.chinese)) {
          final steps = texts.guide.orderOf(sentence).steps.map((step) {
            return step.text;
          }).join();
          expect(
            steps.replaceAll(marks, ''),
            sentence.chinese.replaceAll(marks, ''),
          );
        }
      }
    }
  });

  test('у конструкции есть причина и сравнение с другой', () {
    final note = texts.guide.grammarNotes(read('我把钥匙忘在家里了。')).first;
    expect(note.point.id, 'ba');
    expect(note.use.reason, contains('钥匙'));
    expect(note.use.otherwise, contains('Обычный порядок'));
    for (final point in grammarPoints) {
      expect(grammarReasons.keys, contains(point.id));
    }
    expect(grammarReasons, hasLength(grammarPoints.length));
  });

  test('правило отмечено везде, где оно встретилось', () {
    final sentence = read('我的猫会说法语，但是它只会说“喵”！');
    final note = texts.guide.grammarNotes(sentence).firstWhere((note) {
      return note.point.title.startsWith('会');
    });
    final marked = sentence.parts.where(note.use.uses).map((part) {
      return part.text;
    });
    expect(marked, ['会', '说', '会', '说']);
  });

  test('у каждого слова есть объяснение, у конструкций примеры', () {
    for (final text in texts.textsFor(storage.controller.levelList(1))) {
      for (final sentence in text.sentences) {
        for (final note in texts.guide.wordNotes(sentence)) {
          expect(note.partOfSpeech, isNotEmpty, reason: sentence.chinese);
          expect(note.role.title, isNotEmpty, reason: sentence.chinese);
          expect(note.role.reason, isNotEmpty, reason: sentence.chinese);
        }
        expect(texts.guide.pointsIn(sentence).length, lessThanOrEqualTo(6));
      }
    }
    final notes = texts.guide.grammarNotes(read('我把钥匙忘在家里了。'));
    expect(notes.first.examples, hasLength(3));
    for (final example in notes.first.examples) {
      expect(example.chinese, contains('把'));
    }
  });

  test('у конструкций разные коды, а скрывают они существующие', () {
    final ids = grammarPoints.map((point) {
      return point.id;
    }).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final point in grammarPoints) {
      expect(ids, containsAll(point.hides));
      expect(point.explanation, matches('[а-яё]'));
    }
  });
}
