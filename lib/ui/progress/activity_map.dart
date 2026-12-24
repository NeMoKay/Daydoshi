import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_day.dart';
import '../day_names.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class ActivityScale {
  const ActivityScale._();

  static const List<int> _steps = [1, 15, 40, 80];

  static int get size {
    return _steps.length + 1;
  }

  static int levelOf(int answers) {
    return _steps.where((step) {
      return answers >= step;
    }).length;
  }

  static Color colorOf(Palette palette, int level) {
    if (level == 0) {
      return palette.isDaydoshi ? palette.surfaceMuted : palette.track;
    }
    final share = level / _steps.length;
    return Color.lerp(palette.track, palette.accent, 0.12 + share * 0.88)!;
  }
}

class ActivityMap extends StatefulWidget {
  const ActivityMap({super.key});

  @override
  State<ActivityMap> createState() {
    return _ActivityMapState();
  }
}

class _ActivityMapState extends State<ActivityMap> {
  static const int _longest = 53;
  static const double _names = 34;
  static const double _header = 22;
  static const double _side = 17;
  static const double _gap = 4;

  CalendarDay? _hovered;

  static int _weeksIn(double width) {
    final fitting = (width - _names + _gap) ~/ (_side + _gap);
    return fitting.clamp(1, _longest);
  }

  void _hover(Offset place, CalendarDay start, int weeks) {
    final week = (place.dx - _names) ~/ (_side + _gap);
    final row = (place.dy - _header) ~/ (_side + _gap);
    final inside =
        place.dx >= _names &&
        place.dy >= _header &&
        week < weeks &&
        row < DateTime.daysPerWeek;
    final day = inside
        ? start.plusDays(week * DateTime.daysPerWeek + row)
        : null;
    final today = StudyScope.of(context).today;
    final hovered = day == null || day.compareTo(today) > 0 ? null : day;
    if (hovered != _hovered) {
      setState(() {
        _hovered = hovered;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final today = controller.today;
    return LayoutBuilder(
      builder: (context, constraints) {
        final weeks = _weeksIn(constraints.maxWidth);
        final monday = today.plusDays(1 - today.weekday);
        final start = monday.plusDays(-(weeks - 1) * DateTime.daysPerWeek);
        final answers = [
          for (
            var day = start;
            day.compareTo(today) <= 0;
            day = day.plusDays(1)
          )
            controller.answersOn(day),
        ];
        final active = answers.where((count) {
          return count > 0;
        }).length;
        final total = answers.fold(0, (sum, count) {
          return sum + count;
        });
        final summary =
            '${plural(active, 'день', 'дня', 'дней')} с занятиями '
            'за ${plural(weeks, 'неделю', 'недели', 'недель')}, '
            '${_answers(total)}';
        final hovered = _hovered;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: summary,
              child: MouseRegion(
                onHover: (event) {
                  _hover(event.localPosition, start, weeks);
                },
                onExit: (event) {
                  setState(() {
                    _hovered = null;
                  });
                },
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size(
                      _names + weeks * (_side + _gap) - _gap,
                      _header + DateTime.daysPerWeek * (_side + _gap) - _gap,
                    ),
                    painter: _MapPainter(
                      start: start,
                      answers: answers,
                      hovered: hovered,
                      palette: palette,
                      style: DefaultTextStyle.of(context).style
                          .merge(AppText.muted(context))
                          .copyWith(fontSize: 12, height: 1),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    hovered == null
                        ? summary
                        : '${DayNames.withYear(hovered)}: '
                              '${_answers(controller.answersOn(hovered))}',
                    style: AppText.muted(context),
                  ),
                ),
                const SizedBox(width: 16),
                const _Legend(),
              ],
            ),
          ],
        );
      },
    );
  }

  static String _answers(int count) {
    final word = plural(count, 'ответ', 'ответа', 'ответов').split(' ').last;
    return '${groupedNumber(count)} $word';
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ExcludeSemantics(
      child: Row(
        children: [
          Text('меньше', style: AppText.muted(context)),
          const SizedBox(width: 8),
          for (var level = 0; level < ActivityScale.size; level += 1)
            Container(
              width: 14,
              height: 14,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: ActivityScale.colorOf(palette, level),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          const SizedBox(width: 5),
          Text('больше', style: AppText.muted(context)),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.start,
    required this.answers,
    required this.hovered,
    required this.palette,
    required this.style,
  });

  static const double _step = _ActivityMapState._side + _ActivityMapState._gap;
  static const double _monthRoom = 32;

  final CalendarDay start;
  final List<int> answers;
  final CalendarDay? hovered;
  final Palette palette;
  final TextStyle style;

  void _write(Canvas canvas, String text, Offset place) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, place)
      ..dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final row in const [0, 2, 4, 6]) {
      _write(
        canvas,
        DayNames.weekday(start.plusDays(row)),
        Offset(0, _ActivityMapState._header + row * _step + 2),
      );
    }
    var labelEnd = 0.0;
    for (var index = 0; index < answers.length; index += 1) {
      final day = start.plusDays(index);
      final left =
          _ActivityMapState._names + index ~/ DateTime.daysPerWeek * _step;
      final top =
          _ActivityMapState._header + index % DateTime.daysPerWeek * _step;
      final beginsMonth = day.day == 1 || index == 0;
      if (beginsMonth && left >= labelEnd && left + _monthRoom <= size.width) {
        _write(canvas, DayNames.month(day), Offset(left, 0));
        labelEnd = left + _monthRoom;
      }
      final cell = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left,
          top,
          _ActivityMapState._side,
          _ActivityMapState._side,
        ),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        cell,
        Paint()
          ..color = ActivityScale.colorOf(
            palette,
            ActivityScale.levelOf(answers[index]),
          ),
      );
      if (day == hovered) {
        canvas.drawRRect(
          cell.inflate(1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = palette.text,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter previous) {
    return previous.hovered != hovered ||
        previous.palette != palette ||
        previous.start != start ||
        !listEquals(previous.answers, answers);
  }
}
