class ImportedLine {
  const ImportedLine({
    required this.hanzi,
    required this.pinyin,
    required this.gloss,
  });

  final String hanzi;
  final String pinyin;
  final String gloss;
}

class WordImport {
  const WordImport._();

  static final RegExp _hanzi = RegExp(r'[\u3400-\u9fff]+');
  static final RegExp _brackets = RegExp(r'^\s*[\[(（【]([^\])）】]*)[\])）】]');
  static final RegExp _pinyin = RegExp(
    r"^[a-zāáǎàōóǒòēéěèīíǐìūúǔùǖǘǚǜüńňǹ\s'’0-9-]+",
    caseSensitive: false,
  );
  static final RegExp _separators = RegExp(r'^[\s\t,;:|=—–\-.、，；：]+');
  static final RegExp _translation = RegExp(r'[а-яё]', caseSensitive: false);

  static List<ImportedLine> parse(String text) {
    final lines = <ImportedLine>[];
    final known = <String>{};
    for (final line in text.split(RegExp(r'[\r\n]+'))) {
      for (final item in _parseLine(line)) {
        if (known.add(item.hanzi)) {
          lines.add(item);
        }
      }
    }
    return lines;
  }

  static List<ImportedLine> _parseLine(String line) {
    final match = _hanzi.firstMatch(line);
    if (match == null) {
      return const [];
    }
    final rest = line.substring(match.end);
    if (!_translation.hasMatch(line)) {
      return [
        for (final word in _hanzi.allMatches(line))
          ImportedLine(hanzi: word.group(0)!, pinyin: '', gloss: ''),
      ];
    }
    return [_parseTranslated(match.group(0)!, rest)];
  }

  static ImportedLine _parseTranslated(String hanzi, String rest) {
    var tail = rest.replaceFirstMapped(_brackets, (match) {
      return '${match.group(1)} ';
    });
    tail = tail.replaceFirst(_separators, '');
    final pinyin = _pinyin.firstMatch(tail)?.group(0) ?? '';
    tail = tail.substring(pinyin.length).replaceFirst(_separators, '');
    return ImportedLine(
      hanzi: hanzi,
      pinyin: pinyin.trim(),
      gloss: tail.trim(),
    );
  }
}
