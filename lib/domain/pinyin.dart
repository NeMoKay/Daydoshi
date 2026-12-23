class Pinyin {
  static const Map<String, String> _plainLetters = {
    'ā': 'a',
    'á': 'a',
    'ǎ': 'a',
    'à': 'a',
    'ē': 'e',
    'é': 'e',
    'ě': 'e',
    'è': 'e',
    'ī': 'i',
    'í': 'i',
    'ǐ': 'i',
    'ì': 'i',
    'ō': 'o',
    'ó': 'o',
    'ǒ': 'o',
    'ò': 'o',
    'ū': 'u',
    'ú': 'u',
    'ǔ': 'u',
    'ù': 'u',
    'ü': 'v',
    'ǖ': 'v',
    'ǘ': 'v',
    'ǚ': 'v',
    'ǜ': 'v',
  };

  static String plain(String text) {
    final buffer = StringBuffer();
    for (final letter in text.toLowerCase().split('')) {
      final plainLetter = _plainLetters[letter] ?? letter;
      if (RegExp('^[a-z]\$').hasMatch(plainLetter)) {
        buffer.write(plainLetter);
      }
    }
    return buffer.toString();
  }
}
