import 'sequence_search.dart';
import 'token_dictionary.dart';

class LanguagePair {
  LanguagePair({required this.model, required this.tokens})
    : _search = SequenceSearch(start: tokens.start, end: TokenDictionary.end);

  final SequenceModel model;
  final TokenDictionary tokens;
  final SequenceSearch _search;

  Future<String> translate(String text) async {
    return tokens.decode(await _search.translate(model, tokens.encode(text)));
  }
}

class TextTranslation {
  const TextTranslation({required this.toEnglish, required this.toRussian});

  static final RegExp _sentenceEnd = RegExp(
    r'(?<=[.?!]["”]?)\s+(?=["“]?[A-Z])',
  );
  static final RegExp _quoted = RegExp('"([^"]*)"');
  static final RegExp _speakingIt = RegExp(
    r'\b(it|It)(?= (?:\w+ )?(?:says?|said|speaks?|spoke)\b)',
  );
  static final RegExp _start = RegExp('^[«"(]*[а-яё]');

  final LanguagePair toEnglish;
  final LanguagePair toRussian;

  Future<String> translate(String chinese) async {
    final english = _withSpeaker(chinese, await toEnglish.translate(chinese));
    final result = <String>[];
    for (final sentence in english.split(_sentenceEnd)) {
      if (sentence.isNotEmpty) {
        result.add(await toRussian.translate(sentence));
      }
    }
    return _tidy(result.join(' '));
  }

  static String _withSpeaker(String chinese, String english) {
    if (!chinese.contains('它')) {
      return english;
    }
    return english.replaceAllMapped(_speakingIt, (match) {
      return match.group(1) == 'it' ? 'he' : 'He';
    });
  }

  static String _tidy(String text) {
    final quoted = text.replaceAllMapped(_quoted, (match) {
      return '«${match.group(1)}»';
    });
    return quoted.replaceAll('"', '').replaceFirstMapped(_start, (match) {
      return match.group(0)!.toUpperCase();
    });
  }
}
