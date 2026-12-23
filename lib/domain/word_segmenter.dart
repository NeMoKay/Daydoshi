class WordSegmenter {
  WordSegmenter(Iterable<String> words) : _words = words.toSet() {
    for (final word in _words) {
      if (word.length > _longest) {
        _longest = word.length;
      }
    }
  }

  final Set<String> _words;
  int _longest = 1;

  List<String> split(String text) {
    final parts = <String>[];
    var start = 0;
    while (start < text.length) {
      final part = _longestFrom(text, start);
      parts.add(part);
      start += part.length;
    }
    return parts;
  }

  String _longestFrom(String text, int start) {
    final rest = text.length - start;
    final limit = rest < _longest ? rest : _longest;
    for (var size = limit; size > 1; size -= 1) {
      final part = text.substring(start, start + size);
      if (_words.contains(part)) {
        return part;
      }
    }
    return text[start];
  }
}
