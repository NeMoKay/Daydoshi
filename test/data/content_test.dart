import 'package:daydoshi/app/study_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_storage.dart';

void main() {
  late TestStorage storage;

  setUpAll(() async {
    storage = await TestStorage.create();
  });

  tearDownAll(() async {
    await storage.dispose();
  });

  List<String> find(String query) {
    return [
      for (final entry in storage.controller.search(query)) entry.simplified,
    ];
  }

  test('в каждом уровне HSK 3.0 нужное число слов', () {
    final totals = [
      for (final level in StudyController.levels)
        storage.controller.levelProgress(level).total,
    ];
    expect(totals, [300, 200, 500, 1000]);
  });

  test('у каждого слова есть пиньинь, перевод и пример', () {
    for (final word in storage.storage.content.loadWords()) {
      expect(word.pinyin, isNotEmpty, reason: word.hanzi);
      expect(word.gloss, matches('[а-яё]'), reason: word.hanzi);
      expect(word.exampleChinese, isNotEmpty, reason: word.hanzi);
      expect(word.examplePinyin, isNotEmpty, reason: word.hanzi);
    }
  });

  test('слова в темах подходят по смыслу и есть на каждом уровне', () {
    for (final level in StudyController.levels) {
      final lists = storage.controller.topicLists(level);
      expect(lists.length, greaterThan(15));
      for (final list in lists) {
        expect(list.words.length, greaterThanOrEqualTo(4), reason: list.id);
      }
    }
    final family = storage.controller.topicLists(1).first;
    final words = family.words.map((word) => word.hanzi);
    expect(family.title, 'Семья и люди');
    expect(words, containsAll(['爸爸', '妈妈', '哥哥']));
    expect(words, isNot(contains('飞机')));
  });

  test('поиск по-русски ставит частые точные слова первыми', () {
    expect(find('яблоко').first, '苹果');
    expect(find('учитель').take(3), contains('老师'));
    expect(find('пират').take(5), contains('海盗'));
    expect(find('ещё'), contains('还'));
  });

  test('поиск по пиньиню понимает тоны, пробелы и цифры', () {
    expect(find('pingguo').first, '苹果');
    expect(find('píng guǒ').first, '苹果');
    expect(find('nü').take(5), contains('女'));
    expect(find('ping2guo3').first, '苹果');
  });

  test('поиск по иероглифам находит упрощённые и традиционные', () {
    expect(find('苹果').first, '苹果');
    expect(find('蘋果').first, '苹果');
    expect(find('学').first, '学');
  });

  test('необычный ввод не ломает поиск', () {
    for (final query in [
      '',
      '   ',
      '"',
      "'; --",
      'я"*',
      '***',
      '%',
      '🙂',
      '(',
    ]) {
      expect(() => find(query), returnsNormally, reason: query);
    }
  });
}
