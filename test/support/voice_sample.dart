import 'dart:io';
import 'dart:typed_data';

Float32List readVoice(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  var offset = 12;
  while (_nameAt(bytes, offset) != 'data') {
    offset += 8 + data.getUint32(offset + 4, Endian.little);
  }
  final count = data.getUint32(offset + 4, Endian.little) ~/ 2;
  final start = offset + 8;
  final samples = Float32List(count);
  for (var index = 0; index < count; index += 1) {
    samples[index] = data.getInt16(start + index * 2, Endian.little) / 32768;
  }
  return samples;
}

Float32List readVoiceFile(String path) {
  return readVoice(File(path).readAsBytesSync());
}

String _nameAt(Uint8List bytes, int offset) {
  return String.fromCharCodes(bytes.sublist(offset, offset + 4));
}
