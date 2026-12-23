String plural(int count, String one, String few, String many) {
  final lastTwo = count % 100;
  final last = count % 10;
  if (lastTwo >= 11 && lastTwo <= 14) {
    return '$count $many';
  }
  if (last == 1) {
    return '$count $one';
  }
  if (last >= 2 && last <= 4) {
    return '$count $few';
  }
  return '$count $many';
}

String wordsCount(int count) {
  return plural(count, 'слово', 'слова', 'слов');
}

String groupedNumber(int number) {
  final digits = '$number';
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index += 1) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      buffer.write('\u00a0');
    }
    buffer.write(digits[index]);
  }
  return buffer.toString();
}
