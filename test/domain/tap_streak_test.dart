import 'package:flutter_test/flutter_test.dart';
import 'package:shilao/domain/tap_streak.dart';

void main() {
  late DateTime now;
  late TapStreak streak;

  setUp(() {
    now = DateTime(2026, 12, 24);
    streak = TapStreak(
      goal: 20,
      now: () {
        return now;
      },
    );
  });

  int tapUntil(int limit, Duration step) {
    for (var count = 1; count <= limit; count += 1) {
      now = now.add(step);
      if (streak.tap()) {
        return count;
      }
    }
    return 0;
  }

  test('срабатывает на двадцатом быстром нажатии и начинает заново', () {
    const quick = Duration(milliseconds: 150);
    expect(tapUntil(40, quick), 20);
    expect(tapUntil(19, quick), 0);
    expect(tapUntil(1, quick), 1);
  });

  test('медленные нажатия не считаются', () {
    expect(tapUntil(60, const Duration(seconds: 1)), 0);
  });

  test('пауза сбрасывает счёт', () {
    const quick = Duration(milliseconds: 150);
    expect(tapUntil(19, quick), 0);
    now = now.add(const Duration(seconds: 2));
    expect(tapUntil(19, quick), 0);
    expect(tapUntil(1, quick), 1);
  });
}
