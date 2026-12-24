import '../domain/calendar_day.dart';

class DayNames {
  const DayNames._();

  static const List<String> _months = [
    'января',
    'февраля',
    'марта',
    'апреля',
    'мая',
    'июня',
    'июля',
    'августа',
    'сентября',
    'октября',
    'ноября',
    'декабря',
  ];

  static const List<String> _shortMonths = [
    'янв',
    'фев',
    'мар',
    'апр',
    'май',
    'июн',
    'июл',
    'авг',
    'сен',
    'окт',
    'ноя',
    'дек',
  ];

  static const List<String> _weekdays = [
    'пн',
    'вт',
    'ср',
    'чт',
    'пт',
    'сб',
    'вс',
  ];

  static String full(CalendarDay day) {
    return '${day.day} ${_months[day.month - 1]}';
  }

  static String withYear(CalendarDay day) {
    return '${full(day)} ${day.year}';
  }

  static String month(CalendarDay day) {
    return _shortMonths[day.month - 1];
  }

  static String weekday(CalendarDay day) {
    return _weekdays[day.weekday - 1];
  }
}
