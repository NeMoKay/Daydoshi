import '../data/content_repository.dart';
import '../domain/analysis/pasted_text.dart';
import '../domain/analysis/sentence.dart';
import '../domain/analysis/sentence_guide.dart';
import '../domain/analysis/text_analyzer.dart';
import '../domain/story.dart';
import '../domain/story_writer.dart';
import '../domain/word.dart';
import '../domain/word_example.dart';
import '../domain/word_list.dart';
import 'services.dart';

class ReadingText {
  const ReadingText({
    required this.code,
    required this.title,
    required this.translation,
    required this.sentences,
    required this.listWords,
  });

  final String code;
  final String title;
  final String translation;
  final List<Sentence> sentences;
  final int listWords;
}

class _KnownPhrase {
  const _KnownPhrase(this.translation, this.audio);

  final String translation;
  final String audio;
}

class TextStudio {
  TextStudio({
    required this._content,
    required this._analyzer,
    required this._examplesFor,
    required Iterable<WordExample> examples,
  }) : _allExamples = examples.toList() {
    guide = SentenceGuide(
      analyzer: _analyzer,
      examples: _allExamples,
      moreExamples: _storyExamples,
    );
  }

  static const String phrasesCode = 'phrases';
  static const int storyLimit = 12;
  static const int phraseLimit = 8;

  static final RegExp _signs = RegExp(r'[^\u3400-\u9fffA-Za-z0-9]');

  final ContentRepository _content;
  final List<WordExample> _allExamples;
  final List<WordExample> Function(Word word) _examplesFor;
  final TextAnalyzer _analyzer;
  late final SentenceGuide guide;
  late final List<Story> _stories = _content.loadStories();
  late final StoryWriter _writer = StoryWriter(stories: _stories);
  late final Map<String, _KnownPhrase> _known = {
    for (final story in _stories)
      for (final line in story.allLines)
        _lettersOf(line.chinese): _KnownPhrase(
          line.translation,
          SpeechAssets.storyLine(line),
        ),
    for (final example in _allExamples)
      _lettersOf(example.chinese): _KnownPhrase(
        example.translation,
        SpeechAssets.example(example),
      ),
  };

  List<ReadingText> textsFor(WordList list) {
    final phrases = _phrasesOf(list);
    final stories = _rankedStories(list);
    final words = _hanziOf(list);
    final useful =
        stories.isNotEmpty && _original(stories.first).wordsFrom(words) > 0;
    return [
      if (!useful) ?phrases,
      for (final story in stories) _readVersion(_original(story), words),
      if (useful) ?phrases,
    ];
  }

  ReadingText? restoreText(WordList list, String code) {
    if (code == phrasesCode) {
      return _phrasesOf(list);
    }
    final version = StoryVersion.parse(code, _stories);
    return version == null ? null : _readVersion(version, _hanziOf(list));
  }

  ReadingText writeStory(
    WordList list, {
    required Set<String> read,
    required String current,
  }) {
    final words = _hanziOf(list);
    final version = _writer.write(
      candidates: _rankedStories(list),
      words: words,
      read: read,
      current: current,
    );
    return _readVersion(version, words);
  }

  static StoryVersion _original(Story story) {
    return StoryVersion(story, const []);
  }

  static Set<String> _hanziOf(WordList list) {
    return {for (final word in list.words) word.hanzi};
  }

  List<Sentence> readPasted(String text) {
    final sentences = PastedText.parse(text);
    return [
      for (var index = 0; index < sentences.length; index += 1)
        _readSentence(sentences[index], index + 1),
    ];
  }

  Sentence _readSentence(PastedSentence sentence, int number) {
    final known = _known[_lettersOf(sentence.chinese)];
    return Sentence(
      number: number,
      parts: _analyzer.analyze(sentence.chinese),
      translation: sentence.translation.isEmpty
          ? known?.translation ?? ''
          : sentence.translation,
      audio: known?.audio,
    );
  }

  Iterable<WordExample> _storyExamples() sync* {
    for (final story in _stories) {
      for (final line in story.allLines) {
        final sentence = Sentence(
          number: 1,
          parts: _analyzer.analyze(line.chinese),
          translation: line.translation,
        );
        yield WordExample(
          wordId: 0,
          chinese: line.chinese,
          pinyin: sentence.pinyin,
          translation: line.translation,
          parts: [for (final part in sentence.parts) part.text],
          storyLine: line.code,
        );
      }
    }
  }

  static String _lettersOf(String chinese) {
    return chinese.replaceAll(_signs, '');
  }

  static bool _belongsTo(WordList list, Story story) {
    return list.id == story.listId || list.id.startsWith('${story.listId}/');
  }

  List<Story> _rankedStories(WordList list) {
    if (list.isFromCollection) {
      return _stories.where((story) {
        return _belongsTo(list, story);
      }).toList();
    }
    final levels = list.words.map((word) {
      return word.level;
    });
    final highest = levels.fold(1, (highest, level) {
      return level > highest ? level : highest;
    });
    final words = _hanziOf(list);
    final counts = {
      for (final story in _stories) story.id: _original(story).wordsFrom(words),
    };
    final suitable = _stories.where((story) {
      return story.level <= highest;
    }).toList();
    suitable.sort((left, right) {
      final leftIsOwn = _belongsTo(list, left);
      if (leftIsOwn != _belongsTo(list, right)) {
        return leftIsOwn ? -1 : 1;
      }
      final byWords = counts[right.id]!.compareTo(counts[left.id]!);
      return byWords == 0 ? left.id.compareTo(right.id) : byWords;
    });
    return suitable.take(storyLimit).toList();
  }

  ReadingText _readVersion(StoryVersion version, Set<String> words) {
    final lines = version.lines;
    return ReadingText(
      code: version.code,
      title: version.title,
      translation: version.titleTranslation,
      listWords: version.wordsFrom(words),
      sentences: [
        for (var index = 0; index < lines.length; index += 1)
          Sentence(
            number: index + 1,
            parts: _analyzer.analyze(lines[index].chinese),
            translation: lines[index].translation,
            audio: SpeechAssets.storyLine(lines[index]),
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
      code: phrasesCode,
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
