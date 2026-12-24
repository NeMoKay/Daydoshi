import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shilao/platform/recording_folder.dart';

void main() {
  late Directory temporary;
  late RecordingFolder recordings;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('shilao_voice_');
    recordings = RecordingFolder(Directory(path.join(temporary.path, 'voice')));
  });

  tearDown(() async {
    await temporary.delete(recursive: true);
  });

  test('каждая запись получает своё имя, а старая удаляется', () async {
    final first = await recordings.save(Uint8List.fromList([1]));
    final second = await recordings.save(Uint8List.fromList([2]));
    expect(second, isNot(first));
    expect(File(first).existsSync(), isFalse);
    expect(File(second).readAsBytesSync(), [2]);
  });

  test('занятая старая запись не мешает сохранить новую', () async {
    final busy = Directory(path.join(temporary.path, 'voice', 'busy'));
    await File(path.join(busy.path, 'open.wav')).create(recursive: true);
    final saved = await recordings.save(Uint8List.fromList([3]));
    expect(File(saved).readAsBytesSync(), [3]);
    expect(busy.existsSync(), isTrue);
  });
}
