import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/platform/text_bytes.dart';

void main() {
  test('текст читается в любой кодировке, которую пишут Excel и Pleco', () {
    const text = '爱\tài\tлюбить';
    final little = <int>[0xff, 0xfe];
    final big = <int>[0xfe, 0xff];
    for (final unit in text.codeUnits) {
      little.addAll([unit & 0xff, unit >> 8]);
      big.addAll([unit >> 8, unit & 0xff]);
    }
    expect(textOf(Uint8List.fromList(little)), text);
    expect(textOf(Uint8List.fromList(big)), text);
    expect(textOf(utf8.encode(text)), text);
    expect(textOf(Uint8List(0)), '');
  });
}
