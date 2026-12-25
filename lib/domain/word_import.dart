import 'deck_text.dart';
import 'typed_pinyin.dart';

class ImportedLine {
  const ImportedLine({
    required this.hanzi,
    this.pinyin = '',
    this.gloss = '',
    this.foreignGloss = '',
  });

  final String hanzi;
  final String pinyin;
  final String gloss;
  final String foreignGloss;

  ImportedLine _filledFrom(ImportedLine other) {
    return ImportedLine(
      hanzi: hanzi,
      pinyin: pinyin.isEmpty ? other.pinyin : pinyin,
      gloss: gloss.isEmpty ? other.gloss : gloss,
      foreignGloss: foreignGloss.isEmpty ? other.foreignGloss : foreignGloss,
    );
  }

  @override
  String toString() {
    final word = pinyin.isEmpty ? hanzi : '$hanzi $pinyin';
    final meaning = gloss.isEmpty ? foreignGloss : gloss;
    return meaning.isEmpty ? word : '$word — $meaning';
  }
}

class WordImport {
  const WordImport._();

  static const int _longestGloss = 120;
  static const int _longestCell = 480;
  static const String _sign = '\u3007\u3400-\u9fff';
  static final RegExp _hanzi = RegExp('[$_sign]+');
  static final RegExp _leadingHanzi = RegExp('^[\\[(（【]?([$_sign]+)[\\])）】]?');
  static final RegExp _annotated = RegExp(
    '([$_sign]+) ?\\[([^\\]$_sign]+)\\][ ]*',
  );
  static final RegExp _brackets = RegExp(r'^[\[(（【/]([^\])）】/]*)[\])）】/]');
  static final RegExp _latin = RegExp(
    r"^[^\sа-яё|=—–(\[（【]+(?:[ ]+[^\sа-яё|=—–(\[（【]+)*",
  );
  static final RegExp _word = RegExp(r'\S+');
  static final RegExp _edges = RegExp(
    r'^[\s,;:|=—–\-.、，；：·]+|[\s,;:|=—–\-、，；：]+$',
  );
  static final RegExp _number = RegExp(r'^\d+[.)]\s*');
  static final RegExp _russian = RegExp('[а-яё]', caseSensitive: false);
  static final RegExp _foreign = RegExp('[a-z]', caseSensitive: false);
  static final RegExp _sentenceMark = RegExp('[，。！？、…；：,!?;]');

  static List<ImportedLine> parse(String text) {
    final lines = <ImportedLine>[];
    final known = <String>{};
    for (final cells in DeckText.rows(text)) {
      for (final line in _fromCells(cells)) {
        if (known.add('${line.hanzi} ${line.pinyin}')) {
          lines.add(line);
        }
      }
    }
    return lines;
  }

  static List<ImportedLine> _fromCells(List<String> cells) {
    final place = cells.indexWhere(_hanzi.hasMatch);
    if (place < 0) {
      return const [];
    }
    final after = cells.sublist(place + 1);
    final before = cells.sublist(0, place).reversed.toList();
    final explains = [...after, ...before].any((cell) {
      return _russian.hasMatch(cell) || _foreign.hasMatch(cell);
    });
    if (!explains) {
      return [for (final cell in cells) ..._fromLine(cell)];
    }
    final word = _joined(cells[place]);
    final signs = _hanzi.allMatches(word).toList();
    if (signs.length > 1 && _sentenceMark.hasMatch(word)) {
      return _wordsOf(word);
    }
    var line = _describe(word);
    final hanzi = line.hanzi;
    final useful = [
      for (final cell in after)
        if (!_repeats(hanzi, cell)) _explain(hanzi, _joined(cell)),
    ];
    final readings = useful.where((one) {
      return one.pinyin.isNotEmpty && one.gloss.isEmpty;
    }).toList();
    final meanings = useful.where((one) {
      return !readings.contains(one);
    });
    final earlier = [for (final cell in before) _explain(hanzi, cell)];
    for (final other in [
      ...readings,
      ...meanings.take(1),
      ...earlier,
      ...meanings.skip(1),
    ]) {
      line = line._filledFrom(other);
    }
    return [line];
  }

  static bool _repeats(String hanzi, String cell) {
    final match = _leadingHanzi.firstMatch(cell);
    return cell.isEmpty ||
        match != null &&
            match.group(0) == cell &&
            match.group(1)!.length == hanzi.length;
  }

  static String _joined(String cell) {
    final parts = _annotated.allMatches(cell).toList();
    if (parts.length < 2) {
      return cell;
    }
    final word = parts.map((part) => part.group(1)).join();
    final reading = parts.map((part) => part.group(2)!.trim()).join(' ');
    return '$word [$reading] ${cell.substring(parts.last.end)}';
  }

  static List<ImportedLine> _fromLine(String line) {
    final groups = line.split(';');
    final isRow =
        groups.length > 1 &&
        groups.every((group) {
          return _hanzi.hasMatch(group) && _russian.hasMatch(group);
        });
    if (isRow) {
      return [for (final group in groups) ..._fromLine(group)];
    }
    final text = _joined(line);
    final words = _hanzi.allMatches(text).length;
    if (words == 0) {
      return const [];
    }
    if (words > 1 && !_russian.hasMatch(text)) {
      return _wordsOf(text);
    }
    return [_describe(text)];
  }

  static List<ImportedLine> _wordsOf(String text) {
    return [
      for (final word in _hanzi.allMatches(text))
        ImportedLine(hanzi: word.group(0)!),
    ];
  }

  static ImportedLine _describe(String text) {
    final word = _hanzi.firstMatch(text)!;
    final hanzi = word.group(0)!;
    final line = _explain(hanzi, text.substring(word.end));
    final before = text.substring(0, word.start).replaceFirst(_number, '');
    return line._filledFrom(_explain(hanzi, before));
  }

  static ImportedLine _explain(String hanzi, String text) {
    final cell = text.length > _longestCell
        ? text.substring(0, _longestCell)
        : text;
    var rest = cell.replaceAll(_edges, '');
    var match = _leadingHanzi.firstMatch(rest);
    while (match != null) {
      if (match.group(1)!.length != hanzi.length) {
        return ImportedLine(hanzi: hanzi);
      }
      rest = rest.substring(match.end).replaceAll(_edges, '');
      match = _leadingHanzi.firstMatch(rest);
    }
    final (pinyin, meaning) = _readingOf(hanzi, rest);
    final gloss = _short(meaning.replaceAll(_edges, ''));
    if (_russian.hasMatch(gloss)) {
      return ImportedLine(hanzi: hanzi, pinyin: pinyin, gloss: gloss);
    }
    final foreign = _short(gloss.split(_hanzi).first.replaceAll(_edges, ''));
    final isTranslation =
        _foreign.hasMatch(foreign) && !TypedPinyin.hasTones(foreign);
    return ImportedLine(
      hanzi: hanzi,
      pinyin: pinyin,
      foreignGloss: isTranslation ? foreign : '',
    );
  }

  static (String, String) _readingOf(String hanzi, String text) {
    final brackets = _brackets.firstMatch(text);
    if (brackets != null) {
      final reading = TypedPinyin.read(brackets.group(1)!, hanzi);
      if (reading != null) {
        return (reading, text.substring(brackets.end));
      }
    }
    final typed = _latin.firstMatch(text)?.group(0) ?? '';
    final words = _word.allMatches(typed).take(hanzi.length + 1).toList();
    for (final last in words.reversed) {
      final reading = TypedPinyin.read(typed.substring(0, last.end), hanzi);
      if (reading != null) {
        return (reading, text.substring(last.end));
      }
    }
    return ('', text);
  }

  static String _short(String text) {
    final line = text
        .split('\n')
        .map((part) => part.replaceAll(_edges, ''))
        .where((part) => part.isNotEmpty)
        .join('; ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (line.length <= _longestGloss) {
      return line;
    }
    final start = line.substring(0, _longestGloss - 1);
    final end = start.lastIndexOf(RegExp('[;,. ]'));
    return '${start.substring(0, end < 0 ? start.length : end)}…';
  }
}
