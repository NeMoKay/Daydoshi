import '../data/content_repository.dart';
import '../domain/analysis/pasted_text.dart';
import '../domain/analysis/sentence.dart';
import '../domain/analysis/sentence_guide.dart';
import '../domain/analysis/text_analyzer.dart';
import '../domain/story.dart';
import '../domain/word.dart';
import '../domain/word_example.dart';
import '../domain/word_list.dart';
import 'services.dart';

class ReadingText {
  const ReadingText({
    required this.title,
    required this.translation,
    required this.sentences,
    required this.listWords,
  });

  final String title;
  final String translation;
  final List<Sentence> sentences;
  final int listWords;
}

class TextStudio {
  TextStudio({
    required this._content,
    required List<Word> words,
    required this._examplesFor,
    required Iterable<WordExample> examples,
  }) {
    _analyzer = TextAnalyzer(
      words: [...words, ..._content.loadExtraWords()],
      findEntry: _content.findEntry,
    );
    guide = SentenceGuide(analyzer: _analyzer, examples: examples);
  }

  static const int storyLimit = 12;
  static const int phraseLimit = 8;

  final ContentRepository _content;
  final List<WordExample> Function(Word word) _examplesFor;
  late final TextAnalyzer _analyzer;
  late final SentenceGuide guide;
  late final List<Story> _stories = _content.loadStories();

  List<ReadingText> textsFor(WordList list) {
    final phrases = _phrasesOf(list);
    final stories = _rankedStories(list);
    final useful = stories.isNotEmpty && _wordsIn(stories.first, list) > 0;
    return [
      if (!useful) ?phrases,
      for (final story in stories) _readStory(story, list),
      if (useful) ?phrases,
    ];
  }

  List<Sentence> readPasted(String text) {
    final sentences = PastedText.parse(text);
    return [
      for (var index = 0; index < sentences.length; index += 1)
        Sentence(
          number: index + 1,
          parts: _analyzer.analyze(sentences[index].chinese),
          translation: sentences[index].translation,
        ),
    ];
  }

  List<Story> _rankedStories(WordList list) {
    final levels = list.words.map((word) {
      return word.level;
    });
    final highest = levels.fold(1, (highest, level) {
      return level > highest ? level : highest;
    });
    final counts = {
      for (final story in _stories) story.id: _wordsIn(story, list),
    };
    final suitable = _stories.where((story) {
      return story.level <= highest;
    }).toList();
    suitable.sort((left, right) {
      if (left.listId == list.id || right.listId == list.id) {
        return left.listId == list.id ? -1 : 1;
      }
      final byWords = counts[right.id]!.compareTo(counts[left.id]!);
      return byWords == 0 ? left.id.compareTo(right.id) : byWords;
    });
    return suitable.take(storyLimit).toList();
  }

  int _wordsIn(Story story, WordList list) {
    final text = story.text;
    final hanzi = {for (final word in list.words) word.hanzi};
    return hanzi.where(text.contains).length;
  }

  ReadingText _readStory(Story story, WordList list) {
    return ReadingText(
      title: story.title,
      translation: story.titleTranslation,
      listWords: _wordsIn(story, list),
      sentences: [
        for (var index = 0; index < story.lines.length; index += 1)
          Sentence(
            number: index + 1,
            parts: _analyzer.analyze(story.lines[index].chinese),
            translation: story.lines[index].translation,
            audio: SpeechAssets.storyLine(story, index + 1),
          ),
      ],
    );
  }

  ReadingText? _phrasesOf(WordList list) {
    final examples = <String, WordExample>{};
    for (final word in list.words) {
      if (examples.length >= phraseLimit) {
        break;
      }
      final found = _examplesFor(word);
      if (found.isNotEmpty) {
        examples.putIfAbsent(found.first.chinese, () {
          return found.first;
        });
      }
    }
    if (examples.isEmpty) {
      return null;
    }
    final phrases = examples.values.toList();
    return ReadingText(
      title: list.title,
      translation: 'Отдельные фразы со словами списка',
      listWords: phrases.length,
      sentences: [
        for (var index = 0; index < phrases.length; index += 1)
          Sentence(
            number: index + 1,
            parts: _analyzer.analyze(phrases[index].chinese),
            translation: phrases[index].translation,
            audio: SpeechAssets.example(phrases[index]),
          ),
      ],
    );
  }
}
