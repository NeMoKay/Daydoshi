class ChineseNumber {
  static const Map<String, int> _digits = {
    '零': 0,
    '一': 1,
    '二': 2,
    '两': 2,
    '三': 3,
    '四': 4,
    '五': 5,
    '六': 6,
    '七': 7,
    '八': 8,
    '九': 9,
  };

  static const Map<String, int> _units = {
    '十': 10,
    '百': 100,
    '千': 1000,
    '万': 10000,
  };

  static bool isSign(String sign) {
    return _digits.containsKey(sign) || _units.containsKey(sign);
  }

  static int? parse(String text) {
    if (!text.split('').any(_units.containsKey)) {
      return int.tryParse(
        text.split('').map((sign) {
          return _digits[sign];
        }).join(),
      );
    }
    var total = 0;
    var section = 0;
    int? digit;
    for (final sign in text.split('')) {
      final unit = _units[sign];
      if (unit == null) {
        digit = _digits[sign];
        continue;
      }
      if (unit == 10000) {
        total += (section + (digit ?? 0)) * unit;
        section = 0;
      } else {
        section += (digit ?? 1) * unit;
      }
      digit = null;
    }
    return total + section + (digit ?? 0);
  }
}
