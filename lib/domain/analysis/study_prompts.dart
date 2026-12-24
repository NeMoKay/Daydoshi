import '../word_list.dart';
import 'sentence.dart';

class StudyPrompts {
  const StudyPrompts._();

  static const int wordLimit = 40;

  static String story(WordList list) {
    final words = list.words.take(wordLimit).map((word) {
      return word.hanzi;
    });
    final levels = list.words.map((word) {
      return word.level;
    });
    final highest = levels.fold(1, (highest, level) {
      return level > highest ? level : highest;
    });
    return 'Я учу китайский, мой уровень примерно HSK $highest. '
        'Составь короткий связный текст на китайском, 8–10 предложений, '
        'со словами: ${words.join('、')}.\n'
        'Остальные слова бери простые, не выше моего уровня.\n'
        'Каждое предложение пронумеруй и дай в трёх строках: '
        'иероглифы, пиньинь с тонами, перевод на русский.';
  }

  static String explanation(Sentence sentence, List<Sentence> text) {
    final buffer = StringBuffer(
      'Я учу китайский. Разбери полностью предложение '
      '№${sentence.number}: «${sentence.chinese}»\n'
      '1. Дай пиньинь с тонами и перевод на русский.\n'
      '2. Разбери по словам: слово, часть речи, синтаксическая роль, '
      'объяснение.\n'
      '3. Объясни, почему именно этот порядок слов.\n'
      '4. Назови грамматические конструкции: какие использованы и почему '
      'выбраны они, а не другие похожие.\n'
      '5. К каждой конструкции дай по три простых примера с пиньинем и '
      'переводом.',
    );
    if (text.length > 1) {
      buffer.write('\n\nВесь текст, чтобы был понятен смысл:');
      for (final line in text) {
        buffer.write('\n${line.number}. ${line.chinese}');
      }
    }
    return buffer.toString();
  }
}
