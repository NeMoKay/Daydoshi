import 'dart:convert';
import 'dart:io';

import 'package:daydoshi/domain/syllable.dart';
import 'package:daydoshi/platform/speech_listener.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/voice_sample.dart';

String? packageLibrary() {
  if (!Platform.isMacOS) {
    return null;
  }
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  );
  for (final package in config['packages']) {
    if (package['name'] == 'sherpa_onnx_macos') {
      return Directory.fromUri(Uri.parse('${package['rootUri']}/macos'))
          .absolute
          .path;
    }
  }
  return null;
}

void main() {
  final library = packageLibrary();

  test('слышит правильное слово и замечает не тот тон', () {
    final voice = readVoiceFile('assets/speech/sample.wav');
    final listener = SpeechListener(
      modelFolder: Directory('assets/speech').absolute.path,
      libraryFolder: library,
    );
    final heard = listener.hear(voice, Syllable.split('lǎoshī', count: 2));
    expect(heard?.map((syllable) => syllable.text).toList(), ['lǎo', 'shī']);
    final corrected = listener.hear(voice, Syllable.split('lǎoshì', count: 2));
    expect(corrected?.last.tone, 1);
    expect(File('assets/speech/tokens.txt').existsSync(), isTrue);
  }, skip: library == null ? 'Библиотека есть только в сборке' : false);
}
