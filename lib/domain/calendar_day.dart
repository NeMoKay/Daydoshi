class CalendarDay implements Comparable<CalendarDay> {
  const CalendarDay(this.year, this.month, this.day);

  factory CalendarDay.of(DateTime moment) {
    final local = moment.toLocal();
    return CalendarDay(local.year, local.month, local.day);
  }

  final int year;
  final int month;
  final int day;

  int get weekday {
    return DateTime(year, month, day).weekday;
  }

  CalendarDay plusDays(int days) {
    final moved = DateTime(year, month, day + days);
    return CalendarDay(moved.year, moved.month, moved.day);
  }

  @override
  int compareTo(CalendarDay other) {
    if (year != other.year) {
      return year.compareTo(other.year);
    }
    if (month != other.month) {
      return month.compareTo(other.month);
    }
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarDay &&
        other.year == year &&
        other.month == month &&
        other.day == day;
  }

  @override
  int get hashCode {
    return Object.hash(year, month, day);
  }

  @override
  String toString() {
    return [
      '$year',
      '$month'.padLeft(2, '0'),
      '$day'.padLeft(2, '0'),
    ].join('-');
  }
}
