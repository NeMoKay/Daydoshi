import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/pronunciation.dart';
import 'package:shilao/domain/syllable.dart';

void main() {
  SyllableScore score(String expected, String? heard) {
    return SyllableScore(
      expected: Syllable.split(expected).single,
      heard: heard == null ? null : Syllable.split(heard).single,
    );
  }

  test('пропущенный слог получает ноль и называется пропущенным', () {
    final skipped = score('shuǐ', null);
    expect(skipped.isSkipped, isTrue);
    expect([skipped.sound, skipped.tone, skipped.total], [0, 0, 0]);
    expect(skipped.advice, 'shuǐ: слог пропущен.');
  });

  test('ошибка в звуке не заслоняет ошибку в тоне', () {
    expect(
      score('shuǐ', 'suí').advice,
      'shuǐ: начало звучит как «s», а нужно «sh»; '
      'слышен второй тон (вверх), а нужен третий (вниз и вверх).',
    );
    expect(
      score('fàn', 'fàng').advice,
      'fàn: окончание звучит как «ang», а нужно «an».',
    );
    expect(score('ài', 'hài').advice, 'ài: звучит как «hai», а нужно «ai».');
    expect(score('shuǐ', 'cǎi').advice, contains('«cai»'));
  });

  test('сначала показываются самые серьёзные ошибки', () {
    final report = PronunciationReport([
      score('wǒ', 'wǒ'),
      score('hěn', 'hén'),
      score('xiǎng', 'sàng'),
      score('hē', null),
      score('chá', 'cá'),
    ]);
    expect(report.worst(2), [2, 3]);
    expect(report.worst(9), [1, 2, 3, 4]);
    expect(report.isGood, isFalse);
    expect(report.advice, hasLength(4));
  });
}
