import 'package:daydoshi/domain/calendar_day.dart';
import 'package:daydoshi/domain/progress_book.dart';
import 'package:daydoshi/domain/study_event.dart';
import 'package:flutter_test/flutter_test.dart';

const mode = StudyMode.meaning;
final start = DateTime(2026, 12, 24, 12);

StudyEvent answer(
  String id,
  int wordId,
  Duration offset, {
  bool passed = true,
}) {
  return StudyEvent(
    id: id,
    wordId: wordId,
    kind: StudyEventKind.answer,
    mode: mode,
    passed: passed,
    createdAt: start.add(offset),
  );
}

void main() {
  test('слово считается выученным после двух верных ответов', () {
    final book = ProgressBook();
    book.apply(answer('a', 1, Duration.zero));
    expect(book.statusOf(1, mode), WordStatus.learning);
    book.apply(answer('b', 1, const Duration(minutes: 1)));
    expect(book.statusOf(1, mode), WordStatus.learned);
    expect(book.activityOn(CalendarDay.of(start)).learned, 1);
  });

  test('ошибка возвращает выученное слово на повторение', () {
    final book = ProgressBook();
    book.apply(answer('a', 1, Duration.zero));
    book.apply(answer('b', 1, const Duration(minutes: 1)));
    expect(book.isDue(1, mode, start), isFalse);
    book.apply(answer('c', 1, const Duration(days: 9), passed: false));
    expect(book.statusOf(1, mode), WordStatus.learned);
    expect(book.isDue(1, mode, start.add(const Duration(days: 9))), isTrue);
    expect(book.isSettled(1, mode), isFalse);
  });

  test('верные ответы увеличивают промежуток между повторениями', () {
    final book = ProgressBook();
    book.apply(answer('a', 1, Duration.zero));
    book.apply(answer('b', 1, const Duration(minutes: 1)));
    final firstDue = book.progressOf(1, mode)!.card!.due;
    final firstGap = firstDue.difference(start);
    book.apply(answer('c', 1, firstGap));
    final secondGap = book.progressOf(1, mode)!.card!.due.difference(firstDue);
    expect(secondGap, greaterThan(firstGap));
  });

  test('порядок и повторы событий не меняют итог', () {
    final events = [
      for (var index = 0; index < 40; index += 1)
        answer(
          'event$index',
          index % 5,
          Duration(hours: index * 7),
          passed: index % 6 != 0,
        ),
    ];
    final direct = ProgressBook.replay(events);
    final mixed = ProgressBook.replay([...events.reversed, ...events]);
    for (var wordId = 0; wordId < 5; wordId += 1) {
      final expected = direct.progressOf(wordId, mode)!.card!.toMap();
      expect(mixed.progressOf(wordId, mode)!.card!.toMap(), expected);
    }
    expect(mixed.totalAnswers, 40);
  });

  test('серия дней не обрывается, пока сегодняшний день не закончился', () {
    final book = ProgressBook();
    book.apply(answer('a', 1, Duration.zero));
    book.apply(answer('b', 1, const Duration(days: 1)));
    final secondDay = CalendarDay.of(start.add(const Duration(days: 1)));
    expect(book.streakOn(secondDay), 2);
    expect(book.streakOn(secondDay.plusDays(1)), 2);
    expect(book.streakOn(secondDay.plusDays(2)), 0);
  });
}
