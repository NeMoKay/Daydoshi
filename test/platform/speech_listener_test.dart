import 'dart:convert';
import 'dart:io';

import 'package:shilao/domain/pronunciation.dart';
import 'package:shilao/domain/spoken_phrase.dart';
import 'package:shilao/domain/syllable.dart';
import 'package:shilao/platform/speech_listener.dart';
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
  final skip = library == null ? 'Библиотека есть только в сборке' : false;
  final listener = SpeechListener(
    modelFolder: Directory('assets/speech').absolute.path,
    libraryFolder: library,
  );

  test('слышит правильное слово и замечает не тот тон', () {
    final voice = readVoiceFile('assets/speech/sample.wav');
    final heard = listener.hear(voice, Syllable.split('lǎoshī', count: 2));
    expect(heard?.map((syllable) => syllable?.text).toList(), ['lǎo', 'shī']);
    final corrected = listener.hear(voice, Syllable.split('lǎoshì', count: 2));
    expect(corrected?.last?.tone, 1);
    final phrase = Syllable.split('lǎoshī nǐ hǎo ma', count: 5);
    final part = listener.hear(voice, phrase);
    expect(part?.map((syllable) => syllable?.text).toList(), [
      'lǎo',
      'shī',
      null,
      null,
      null,
    ]);
    expect(File('assets/speech/tokens.txt').existsSync(), isTrue);
  }, skip: skip);

  group('в целой фразе', () {
    PronunciationReport? check(String chinese, String pinyin) {
      final expected = SpokenPhrase.read(chinese, pinyin)!.spoken;
      final heard = listener.hear(
        readVoiceFile('test/support/phrase.wav'),
        expected,
      );
      if (heard == null) {
        return null;
      }
      return PronunciationReport([
        for (var index = 0; index < expected.length; index += 1)
          SyllableScore(expected: expected[index], heard: heard[index]),
      ]);
    }

    test('верное произношение получает сто баллов', () {
      final report = check('这里的风景很美。', 'Zhèlǐ de fēngjǐng hěn měi.');
      expect(report?.total, 100);
      expect(report?.advice, isEmpty);
    });

    test('ошибка в тоне и в звуке находится на своём месте', () {
      final tone = check('这里的风景很美。', 'Zhèlǐ de féngjǐng hěn měi.');
      expect(tone?.worst(9), [3]);
      expect(tone?.syllables[3].heard?.tone, 1);
      final sound = check('这里的风景很美。', 'Zhèlǐ de fēngqǐng hěn měi.');
      expect(sound?.worst(9), [4]);
      expect(sound?.syllables[4].heard?.initial, 'j');
    });

    test('пропущенный слог назван пропущенным', () {
      final report = check('这里的山风景很美。', 'Zhèlǐ de shān fēngjǐng hěn měi.');
      expect(report?.worst(9), [3]);
      expect(report?.syllables[3].isSkipped, isTrue);
    });

    test('другая фраза не засчитывается', () {
      expect(check('妈妈去买水果。', 'Māma qù mǎi shuǐguǒ.'), isNull);
    });
  }, skip: skip);
}
