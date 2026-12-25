import 'syllable.dart';

class SpokenSign {
  const SpokenSign({
    required this.text,
    required this.written,
    required this.spoken,
    this.opening = '',
    this.closing = '',
  });

  final String text;
  final Syllable written;
  final Syllable spoken;
  final String opening;
  final String closing;
}

class SpokenPhrase {
  const SpokenPhrase(this.signs);

  static const int longest = 30;
  static const String _smallR = '儿';
  static const String _openingMarks = '“‘（《「『【(«';
  static final RegExp _hanzi = RegExp(r'[\u3400-\u9fff]');
  static final RegExp _gaps = RegExp(r"[^a-zāáǎàēéěèīíǐìōóǒòūúǔùüǖǘǚǜńňǹ'’]+");

  final List<SpokenSign> signs;

  static SpokenPhrase? read(String chinese, String pinyin) {
    final pieces = _piecesOf(chinese);
    final syllables = [
      for (final word in pinyin.toLowerCase().split(_gaps))
        ...Syllable.split(word),
    ];
    final joined = <_Piece>[];
    var place = 0;
    for (final syllable in syllables) {
      if (place == pieces.length) {
        return null;
      }
      var piece = pieces[place];
      place += 1;
      final hasMore = syllable.erhua && place < pieces.length;
      if (hasMore && pieces[place].text == _smallR) {
        piece = piece.joinedWith(pieces[place]);
        place += 1;
      }
      joined.add(piece);
    }
    if (joined.isEmpty || place < pieces.length) {
      return null;
    }
    final characters = joined.map((piece) {
      return piece.text[0];
    }).join();
    final spoken = Syllable.spoken(characters, syllables);
    return SpokenPhrase([
      for (var index = 0; index < joined.length; index += 1)
        SpokenSign(
          text: joined[index].text,
          written: syllables[index],
          spoken: spoken[index],
          opening: joined[index].opening,
          closing: joined[index].closing,
        ),
    ]);
  }

  static List<_Piece> _piecesOf(String chinese) {
    final pieces = <_Piece>[];
    var opening = '';
    for (final sign in chinese.replaceAll(RegExp(r'\s'), '').split('')) {
      if (_hanzi.hasMatch(sign)) {
        pieces.add(_Piece(text: sign, opening: opening));
        opening = '';
      } else if (pieces.isEmpty || _openingMarks.contains(sign)) {
        opening += sign;
      } else {
        final last = pieces.removeLast();
        pieces.add(last.closedWith(opening + sign));
        opening = '';
      }
    }
    return pieces;
  }

  List<List<int>> get clauses {
    final result = <List<int>>[[]];
    for (var index = 0; index < signs.length; index += 1) {
      result.last.add(index);
      if (signs[index].closing.isNotEmpty && index + 1 < signs.length) {
        result.add([]);
      }
    }
    return result;
  }

  List<Syllable> get spoken {
    return [for (final sign in signs) sign.spoken];
  }

  bool get isComfortable {
    return signs.length <= longest;
  }
}

class _Piece {
  const _Piece({required this.text, this.opening = '', this.closing = ''});

  final String text;
  final String opening;
  final String closing;

  _Piece joinedWith(_Piece next) {
    return _Piece(
      text: '$text${next.text}',
      opening: opening,
      closing: '$closing${next.closing}',
    );
  }

  _Piece closedWith(String mark) {
    return _Piece(text: text, opening: opening, closing: '$closing$mark');
  }
}
