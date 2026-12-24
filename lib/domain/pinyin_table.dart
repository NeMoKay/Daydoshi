import 'syllable.dart';
import 'word.dart';

class PinyinRow {
  const PinyinRow({required this.plain, required this.words});

  final String plain;
  final Map<int, Word> words;
}

class PinyinTable {
  PinyinTable(Iterable<Word> words) {
    for (final word in words) {
      _add(word);
    }
    for (final rows in _rows.values) {
      rows.sort((left, right) {
        return left.plain.compareTo(right.plain);
      });
    }
  }

  static const String withoutInitial = '';
  static const List<List<String>> groups = [
    ['b', 'p', 'm', 'f'],
    ['d', 't', 'n', 'l'],
    ['g', 'k', 'h'],
    ['j', 'q', 'x'],
    ['zh', 'ch', 'sh', 'r'],
    ['z', 'c', 's'],
    ['y', 'w', withoutInitial],
  ];

  final Map<String, List<PinyinRow>> _rows = {};

  List<PinyinRow> rowsOf(String initial) {
    return _rows[initial] ?? const [];
  }

  void _add(Word word) {
    final count = word.characters.length;
    final written = Syllable.split(word.pinyin, count: count);
    if (written.length != count) {
      return;
    }
    final spoken = Syllable.spoken(word.hanzi, written);
    for (var index = 0; index < count; index += 1) {
      final syllable = written[index];
      final weak = syllable.tone == Syllable.neutralTone && count > 1;
      if (syllable.erhua || weak || spoken[index].tone != syllable.tone) {
        continue;
      }
      final words = _rowOf(syllable).words;
      final known = words[syllable.tone];
      if (known == null || _isSimpler(word, known)) {
        words[syllable.tone] = word;
      }
    }
  }

  static bool _isSimpler(Word word, Word known) {
    final length = word.characters.length;
    final knownLength = known.characters.length;
    if (length != knownLength) {
      return length < knownLength;
    }
    return word.level < known.level;
  }

  PinyinRow _rowOf(Syllable syllable) {
    final rows = _rows.putIfAbsent(syllable.initial, () {
      return [];
    });
    for (final row in rows) {
      if (row.plain == syllable.plain) {
        return row;
      }
    }
    final row = PinyinRow(plain: syllable.plain, words: {});
    rows.add(row);
    return row;
  }
}
