import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_day.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class WeekMarks extends StatelessWidget {
  const WeekMarks({super.key, this.size = 38, this.onWater = false});

  static const List<String> _names = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];

  final double size;
  final bool onWater;

  @override
  Widget build(BuildContext context) {
    final today = StudyScope.of(context).today;
    final monday = today.plusDays(1 - today.weekday);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var index = 0; index < _names.length; index += 1)
          _DayMark(
            name: _names[index],
            day: monday.plusDays(index),
            today: today,
            size: size,
            onWater: onWater,
          ),
      ],
    );
  }
}

class _DayMark extends StatelessWidget {
  const _DayMark({
    required this.name,
    required this.day,
    required this.today,
    required this.size,
    required this.onWater,
  });

  final String name;
  final CalendarDay day;
  final CalendarDay today;
  final double size;
  final bool onWater;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final active = StudyScope.of(context).activityOn(day).answers > 0;
    return Semantics(
      label: active ? '$name, были занятия' : '$name, занятий нет',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active
                  ? palette.strong
                  : onWater
                  ? palette.surface.withValues(alpha: 0.42)
                  : palette.surfaceMuted,
              border: day == today
                  ? Border.all(color: palette.text, width: 2)
                  : null,
            ),
            child: active
                ? Icon(
                    AppIcons.checkBold,
                    size: size * 0.46,
                    color: palette.onStrong,
                  )
                : null,
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: AppText.muted(context).copyWith(
              fontSize: max(12, size * 0.34 + 2),
              color: onWater ? palette.text : palette.textMuted,
              fontWeight: day == today ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
