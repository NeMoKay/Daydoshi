import 'dart:convert';
import 'dart:typed_data';

String textOf(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length >= 2 && data.getUint16(0) == 0xfffe) {
    return _wideText(data, Endian.little);
  }
  if (bytes.length >= 2 && data.getUint16(0) == 0xfeff) {
    return _wideText(data, Endian.big);
  }
  return utf8.decode(bytes, allowMalformed: true);
}

String _wideText(ByteData data, Endian order) {
  return String.fromCharCodes([
    for (var index = 2; index + 1 < data.lengthInBytes; index += 2)
      data.getUint16(index, order),
  ]);
}
