import 'word.dart';
import 'word_list.dart';

class WordCollection {
  const WordCollection({
    required this.code,
    required this.title,
    required this.sections,
  });

  final String code;
  final String title;
  final List<WordList> sections;

  WordList get everything {
    final words = <int, Word>{};
    for (final section in sections) {
      for (final word in section.words) {
        words.putIfAbsent(word.id, () {
          return word;
        });
      }
    }
    return WordList(
      id: code,
      title: 'Все слова «$title»',
      level: Word.collectionLevel,
      words: words.values.toList(),
    );
  }

  List<WordList> get lists {
    return [everything, ...sections];
  }
}
