class DeckText {
  const DeckText._();

  static const String _tab = '\t';
  static const Map<String, String> _namedSeparators = {
    'tab': _tab,
    'comma': ',',
    'semicolon': ';',
    'pipe': '|',
    'colon': ':',
    'space': ' ',
  };
  static const List<String> _serviceColumns = [
    'guid column',
    'notetype column',
    'deck column',
    'tags column',
  ];
  static const Map<String, String> _entities = {
    'nbsp': ' ',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'amp': '&',
  };
  static final RegExp _header = RegExp(
    r'^#([a-z ]+):(.*)$',
    caseSensitive: false,
  );
  static final RegExp _quotedCell = RegExp(
    r'(?:([,;|])|^)"[^"\n]*"(?:[ ]*([,;|])|[ ]*$)',
    multiLine: true,
  );
  static final RegExp _hiddenBlock = RegExp(
    r'<(style|script)[\s\S]*?</\1>',
    caseSensitive: false,
  );
  static final RegExp _lineTag = RegExp(
    r'<(?:br|hr|/?(?:div|p|li|ul|ol|tr|table|h[1-6]))\b[^>]*>',
    caseSensitive: false,
  );
  static final RegExp _tag = RegExp(r'</?[a-zA-Z!][^>]*>');
  static final RegExp _sound = RegExp(r'\[sound:[^\]]*\]');
  static final RegExp _cloze = RegExp(r'\{\{c\d+::(.*?)(?:::.*?)?\}\}');
  static final RegExp _entity = RegExp(r'&(#x?[0-9a-fA-F]+|[a-z]+);');
  static final RegExp _privateSign = RegExp('[\ue000-\uf8ff]');

  static List<List<String>> rows(String text) {
    final lines = text
        .replaceFirst('\ufeff', '')
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .split('\n');
    final headers = <String, String>{};
    while (lines.isNotEmpty) {
      final match = _header.firstMatch(lines.first);
      if (match == null) {
        break;
      }
      headers[match.group(1)!.trim().toLowerCase()] = match.group(2)!.trim();
      lines.removeAt(0);
    }
    final body = lines.join('\n');
    final separator = _separatorOf(body, headers);
    final rows = [
      for (final cells in _read(body, separator))
        if (!_isRemark(cells.first, headers)) _withoutService(cells, headers),
    ];
    if (rows.isNotEmpty && rows.first.contains('拼音')) {
      rows.removeAt(0);
    }
    return rows;
  }

  static bool _isRemark(String cell, Map<String, String> headers) {
    return cell.startsWith('//') || headers.isNotEmpty && cell.startsWith('#');
  }

  static String? _separatorOf(String body, Map<String, String> headers) {
    final named = headers['separator'];
    if (named != null && named.isNotEmpty) {
      return _namedSeparators[named.toLowerCase()] ?? named;
    }
    if (body.contains(_tab)) {
      return _tab;
    }
    for (final match in _quotedCell.allMatches(body)) {
      final separator = match.group(1) ?? match.group(2);
      if (separator != null) {
        return separator;
      }
    }
    return null;
  }

  static List<String> _withoutService(
    List<String> cells,
    Map<String, String> headers,
  ) {
    final skipped = {
      for (final name in _serviceColumns) int.tryParse(headers[name] ?? ''),
    };
    return [
      for (var index = 0; index < cells.length; index += 1)
        if (!skipped.contains(index + 1)) plain(cells[index]),
    ];
  }

  static Iterable<List<String>> _read(String body, String? separator) sync* {
    if (separator == null) {
      for (final line in body.split('\n')) {
        yield [line];
      }
      return;
    }
    var cells = <String>[];
    var index = 0;
    while (index <= body.length) {
      final (cell, end) = _cellAt(body, index, separator);
      cells.add(cell);
      if (body.startsWith(separator, end)) {
        index = end + separator.length;
        continue;
      }
      yield cells;
      cells = <String>[];
      index = end + 1;
    }
  }

  static (String, int) _cellAt(String body, int start, String separator) {
    final closing = _closingQuote(body, start, separator);
    if (closing != null) {
      final cell = body.substring(start + 1, closing).replaceAll('""', '"');
      return (cell, closing + 1);
    }
    final newLine = body.indexOf('\n', start);
    final limit = newLine < 0 ? body.length : newLine;
    final next = body.indexOf(separator, start);
    final end = next < 0 || next > limit ? limit : next;
    return (body.substring(start, end), end);
  }

  static int? _closingQuote(String body, int start, String separator) {
    if (!body.startsWith('"', start)) {
      return null;
    }
    var index = body.indexOf('"', start + 1);
    while (index >= 0 && body.startsWith('""', index)) {
      index = body.indexOf('"', index + 2);
    }
    if (index < 0) {
      return null;
    }
    final end = index + 1;
    final closes =
        end == body.length ||
        body.startsWith('\n', end) ||
        body.startsWith(separator, end);
    return closes ? index : null;
  }

  static String plain(String cell) {
    final text = cell
        .replaceAll(_hiddenBlock, ' ')
        .replaceAll(_lineTag, '\n')
        .replaceAll(_tag, '')
        .replaceAll(_sound, ' ')
        .replaceAllMapped(_cloze, (match) {
          return match.group(1)!;
        })
        .replaceAllMapped(_entity, _decoded)
        .replaceAll('\ueab1', '\n')
        .replaceAll(_privateSign, '')
        .replaceAll('\u00a0', ' ');
    return [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ].join('\n');
  }

  static String _decoded(Match match) {
    final name = match.group(1)!;
    if (!name.startsWith('#')) {
      return _entities[name] ?? match.group(0)!;
    }
    final isHex = name.startsWith('#x');
    final code = int.tryParse(
      name.substring(isHex ? 2 : 1),
      radix: isHex ? 16 : 10,
    );
    if (code == null || code > 0x10ffff) {
      return '';
    }
    return String.fromCharCode(code);
  }
}
