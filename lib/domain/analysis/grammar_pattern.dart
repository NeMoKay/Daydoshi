import 'sentence_part.dart';

class GrammarPattern {
  GrammarPattern(String source)
    : _expression = _compile(source),
      isLong = source.contains('…'),
      isOpen = _open.hasMatch(source);

  static const String _word = r'[^/ ]+/[a-z]+ ';
  static const String _any = r'[^ ]+ ';
  static const String _mark = r'[^/ ]+/\. ';

  static final RegExp _open = RegExp(r'…( [^ ]*[？?>$][^ ]*)*$');

  final RegExp _expression;
  final bool isLong;
  final bool isOpen;

  static String describe(List<SentencePart> parts) {
    final buffer = StringBuffer();
    for (final part in parts) {
      final kinds = part.kinds.map((kind) {
        return kind.code;
      }).join();
      buffer.write('${part.text}/${part.isPunctuation ? '.' : kinds} ');
    }
    return buffer.toString();
  }

  bool matches(String description) {
    return _expression.hasMatch(description);
  }

  List<(int, int)> findAll(String description) {
    return [
      for (final match in _expression.allMatches(description))
        _place(description, match),
    ];
  }

  static (int, int) _place(String description, RegExpMatch match) {
    final start = ' '.allMatches(description.substring(0, match.start)).length;
    final size = ' '.allMatches(match.group(0)!).length;
    return (start, start + size);
  }

  static RegExp _compile(String source) {
    final parts = source.trim().split(RegExp(' +')).map(_element).join();
    return RegExp('(?:^|(?<= ))$parts');
  }

  static String _element(String element) {
    if (element.startsWith('!<')) {
      return '(?<!(?:^| )(?:${element.substring(2)})/[a-z.]+ )';
    }
    if (element.startsWith('!')) {
      return '(?!${_element(element.substring(1))})';
    }
    if (element.length > 1 && element.endsWith('?')) {
      return '(?:${_element(element.substring(0, element.length - 1))})?';
    }
    if (element.length > 1 && element.endsWith('*') && element != '{*}') {
      return '(?:${_element(element.substring(0, element.length - 1))})*?';
    }
    switch (element) {
      case '…':
        return '(?:$_any)*?';
      case '~':
        return '(?:$_word)*?';
      case '^':
        return r'(?:(?<![^ ] )|(?<=/\. ))';
      case r'$':
        return '(?:$_mark)*\$';
      case '>':
        return '(?=$_mark|\$)';
      case '#':
        return r'(?<same>[^/ ]+)/[a-z]*[vam][a-z]* ';
      case '=':
        return r'\k<same>/[a-z]+ ';
      case '{*}':
        return _word;
    }
    if (element.startsWith('{')) {
      return _ofKind(element.substring(1, element.length - 1));
    }
    return '(?:$element)/[a-z.]+ ';
  }

  static String _ofKind(String codes) {
    final [wanted, ...unwanted] = codes.split('-');
    final guard = unwanted.isEmpty ? '' : '(?![a-z]*[${unwanted.join()}])';
    return '[^/ ]+/$guard[a-z]*[$wanted][a-z]* ';
  }
}
