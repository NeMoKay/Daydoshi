import 'dictionary_entry.dart';

class DictionaryRanking {
  DictionaryRanking(String query) : _query = normalize(query);

  final String _query;

  static String normalize(String text) {
    return text.trim().toLowerCase().replaceAll('ё', 'е');
  }

  List<DictionaryEntry> sort(List<DictionaryEntry> entries) {
    final ranked = [
      for (var index = 0; index < entries.length; index += 1)
        _RankedEntry(
          entry: entries[index],
          relevance: _relevanceOf(entries[index]),
          position: index,
        ),
    ];
    ranked.sort(_compare);
    return [for (final item in ranked) item.entry];
  }

  static int _compare(_RankedEntry left, _RankedEntry right) {
    if (left.relevance != right.relevance) {
      return left.relevance.compareTo(right.relevance);
    }
    final leftLevel = left.entry.level ?? 99;
    final rightLevel = right.entry.level ?? 99;
    if (leftLevel != rightLevel) {
      return leftLevel.compareTo(rightLevel);
    }
    return left.position.compareTo(right.position);
  }

  int _relevanceOf(DictionaryEntry entry) {
    var best = 40;
    for (var index = 0; index < entry.senses.length; index += 1) {
      final relevance = _relevanceOfSense(entry.senses[index]) * 4 + index ~/ 2;
      if (relevance < best) {
        best = relevance;
      }
    }
    return best;
  }

  int _relevanceOfSense(String sense) {
    final parts = normalize(sense).split(RegExp(r'[;,]'));
    var best = 9;
    for (final part in parts) {
      final meaning = part.replaceAll(RegExp(r'\(.*?\)'), '').trim();
      if (meaning == _query) {
        return 0;
      }
      if (meaning.startsWith('$_query ')) {
        best = best < 1 ? best : 1;
      } else if (' $meaning '.contains(' $_query ')) {
        best = best < 2 ? best : 2;
      } else if (meaning.startsWith(_query)) {
        best = best < 3 ? best : 3;
      }
    }
    return best;
  }
}

class _RankedEntry {
  const _RankedEntry({
    required this.entry,
    required this.relevance,
    required this.position,
  });

  final DictionaryEntry entry;
  final int relevance;
  final int position;
}
