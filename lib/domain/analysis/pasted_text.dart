class PastedSentence {
  const PastedSentence({required this.chinese, this.translation = ''});

  final String chinese;
  final String translation;
}

class PastedText {
  const PastedText._();

  static const int sentenceLimit = 80;

  static final RegExp _chinese = RegExp(r'[\u3400-\u9fff]');
  static final RegExp _russian = RegExp('[А-Яа-яЁё]');
  static final RegExp _number = RegExp(
    r'^\s*(?:[-*#•>]+\s*)*(?:№\s*)?(\d{1,3})\s*[.)、．:：]\s*',
  );
  static final RegExp _marks = RegExp(r'^[-*#•>\s]+|[*]+');
  static final RegExp _label = RegExp(
    r'^(?:перевод|китайский|текст|иероглифы|предложение)\s*[:：]\s*',
    caseSensitive: false,
  );
  static final RegExp _closing = RegExp(r'^[。！？.!?…”’」』）»]*');
  static final RegExp _closingQuoted = RegExp(r'^[。！？.!?…]*"?[。！？.!?…”’」』）»]*');
  static final RegExp _sideNote = RegExp(r'[(（][^()（）\u3400-\u9fff]*[)）]');
  static final RegExp _sentence = RegExp(r'[^。！？…]+(?:[。！？…]+[”’」』）]*)?');
  static final RegExp _russianSentence = RegExp(r'[^.!?…]+[.!?…]*[»"]*');
  static final RegExp _signs = RegExp(
    r'[\u3400-\u9fff，。！？、；：“”‘’（）《》…—A-Za-z0-9]',
  );
  static const Map<String, String> _punctuation = {
    ',': '，',
    '.': '。',
    '?': '？',
    '!': '！',
    ';': '；',
    ':': '：',
    '«': '“',
    '»': '”',
  };

  static bool hasChinese(String text) {
    return _chinese.hasMatch(text);
  }

  static List<PastedSentence> parse(String text) {
    final chinese = <String>[];
    final translations = <int, String>{};
    var lastLine = <int>[];
    for (final source in text.split('\n')) {
      final number = _number.firstMatch(source);
      final line = source
          .replaceFirst(_number, '')
          .replaceAll(_marks, '')
          .replaceFirst(_label, '')
          .trim();
      if (hasChinese(line)) {
        final end = line.lastIndexOf(_chinese) + 1;
        final tail = line.substring(end);
        final body = line.substring(0, end);
        final quoted = '"'.allMatches(body).length.isOdd;
        final closing = (quoted ? _closingQuoted : _closing).stringMatch(tail)!;
        final sentences = _splitChinese(body + closing);
        lastLine = [
          for (var index = 0; index < sentences.length; index += 1)
            chinese.length + index,
        ];
        chinese.addAll(sentences);
        final note = _translationIn(tail.substring(closing.length));
        if (note.isNotEmpty) {
          _attach(note, lastLine, translations);
        }
      } else if (_russian.hasMatch(line)) {
        final target = int.tryParse(number?.group(1) ?? '');
        final numbered =
            target != null &&
            target >= 1 &&
            target <= chinese.length &&
            !translations.containsKey(target - 1);
        if (numbered) {
          translations[target - 1] = line;
        } else if (lastLine.isNotEmpty &&
            !translations.containsKey(lastLine.last)) {
          _attach(line, lastLine, translations);
        }
      }
    }
    return [
      for (var index = 0; index < chinese.length; index += 1)
        if (index < sentenceLimit)
          PastedSentence(
            chinese: chinese[index],
            translation: translations[index] ?? '',
          ),
    ];
  }

  static String _translationIn(String tail) {
    final start = tail.indexOf(_russian);
    if (start < 0) {
      return '';
    }
    return tail.substring(start).replaceFirst(RegExp(r'[)）\s]+$'), '');
  }

  static void _attach(
    String translation,
    List<int> sentences,
    Map<int, String> translations,
  ) {
    final parts = [
      for (final match in _russianSentence.allMatches(translation))
        if (match.group(0)!.trim().isNotEmpty) match.group(0)!.trim(),
    ];
    if (parts.length == sentences.length) {
      for (var index = 0; index < parts.length; index += 1) {
        translations[sentences[index]] = parts[index];
      }
      return;
    }
    translations[sentences.last] = translation;
  }

  static List<String> _splitChinese(String line) {
    final buffer = StringBuffer();
    var quoted = false;
    for (final sign in line.replaceAll(_sideNote, '').split('')) {
      var fixed = _punctuation[sign] ?? sign;
      if (sign == '"') {
        fixed = quoted ? '”' : '“';
        quoted = !quoted;
      }
      if (_signs.hasMatch(fixed)) {
        buffer.write(fixed);
      }
    }
    return [
      for (final match in _sentence.allMatches(buffer.toString()))
        if (hasChinese(match.group(0)!)) match.group(0)!,
    ];
  }
}
