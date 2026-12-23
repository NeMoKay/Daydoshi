import 'syllable.dart';

class TonedText {
  const TonedText({required this.text, this.tone});

  final String text;
  final int? tone;

  static final RegExp _word = RegExp(
    "[a-zāáǎàēéěèīíǐìōóǒòūúǔùüǖǘǚǜńňǹ][a-zāáǎàēéěèīíǐìōóǒòūúǔùüǖǘǚǜńňǹ'’]*",
    caseSensitive: false,
  );
  static final RegExp _separator = RegExp("['’]");

  static List<TonedText> split(String pinyin, {int? count}) {
    final pieces = <TonedText>[];
    var end = 0;
    final matches = _word.allMatches(pinyin).toList();
    for (final match in matches) {
      if (match.start > end) {
        pieces.add(TonedText(text: pinyin.substring(end, match.start)));
      }
      pieces.addAll(
        _splitWord(match[0]!, count: matches.length == 1 ? count : null),
      );
      end = match.end;
    }
    if (end < pinyin.length) {
      pieces.add(TonedText(text: pinyin.substring(end)));
    }
    return pieces;
  }

  static List<TonedText> _splitWord(String word, {int? count}) {
    final pieces = <TonedText>[];
    var position = 0;
    for (final syllable in Syllable.split(word, count: count)) {
      final start = position;
      var letters = syllable.text.length;
      while (letters > 0 && position < word.length) {
        if (!_separator.hasMatch(word[position])) {
          letters -= 1;
        }
        position += 1;
      }
      if (letters > 0) {
        return [TonedText(text: word)];
      }
      pieces.add(
        TonedText(text: word.substring(start, position), tone: syllable.tone),
      );
    }
    if (pieces.isEmpty || position < word.length) {
      return [TonedText(text: word)];
    }
    return pieces;
  }
}
