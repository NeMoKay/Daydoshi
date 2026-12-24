import 'package:shilao/app/study_controller.dart';
import 'package:shilao/domain/word.dart';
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
    expect(totals, [389, 315, 664, 1217, 1640]);
  });

  test('слова из официального списка сохранили номера', () {
    final byId = {
      for (final word in storage.storage.content.loadWords()) word.id: word,
    };
    for (var id = 1; id <= 3600; id += 1) {
      expect(byId[id], isNotNull, reason: '$id');
    }
    expect(byId[1]!.hanzi, '爱');
    expect(byId[2000]!.level, 4);
    expect(byId[2001]!.level, 5);
  });

  test('коллекции собраны из слов с примерами', () {
    final controller = storage.controller;
    expect(
      [for (final collection in controller.collections) collection.title],
      ['Наруто', 'Ван-Пис', 'Менеджер по продажам'],
    );
    for (final collection in controller.collections) {
      expect(collection.sections, hasLength(4));
      expect(collection.everything.words.length, greaterThan(70));
      for (final list in collection.lists) {
        expect(controller.findList(list.id)!.title, list.title);
        expect(list.levelName, 'коллекция');
        for (final word in list.words) {
          expect(word.exampleChinese, contains(word.characters.first));
        }
      }
    }
  });

  test('слова коллекций не попадают в курс, пока их не выбрали', () {
    final controller = storage.controller;
    bool isFromCollection(Word word) {
      return word.isFromCollection;
    }

    expect(controller.courseWords.where(isFromCollection), isEmpty);
    expect(controller.todayPlan().newWords.where(isFromCollection), isEmpty);
    final naruto = controller.collections.first.everything;
    controller.toggleFavourite(naruto);
    expect(controller.todayPlan().newWords.every(naruto.contains), isTrue);
    controller.toggleFavourite(naruto);
  });

  test('у каждого слова есть пиньинь, перевод и пример', () {
    for (final word in storage.storage.content.loadWords()) {
      expect(word.pinyin, isNotEmpty, reason: word.hanzi);
      expect(word.gloss, matches('[А-Яа-яё]'), reason: word.hanzi);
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
