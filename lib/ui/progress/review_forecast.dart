import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../day_names.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class ReviewForecast extends StatelessWidget {
  const ReviewForecast({super.key});

  static const double _height = 148;
  static const double _shortest = 4;

  String _nameOf(BuildContext context, int index) {
    if (index == 0) {
      return 'сегодня';
    }
    return DayNames.weekday(StudyScope.of(context).today.plusDays(index));
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final counts = controller.reviewForecast();
    final highest = counts.fold(1, max);
    return SizedBox(
      height: _height + 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, count) in counts.indexed)
            Expanded(
              child: Tooltip(
                message:
                    '${DayNames.full(controller.today.plusDays(index))}: '
                    '${wordsCount(count)}',
                excludeFromSemantics: true,
                child: Semantics(
                  label: '${_nameOf(context, index)}, ${wordsCount(count)}',
                  excludeSemantics: true,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '$count',
                        style: AppText.body(context).copyWith(
                          height: 1.2,
                          fontWeight: index == 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 5),
                      AnimatedContainer(
                        duration: AppMotion.grow,
                        curve: AppMotion.arrive,
                        width: 24,
                        height: max(_shortest, _height * count / highest),
                        decoration: BoxDecoration(
                          color: count == 0 ? palette.track : palette.accent,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                      Container(height: 1, color: palette.track),
                      const SizedBox(height: 7),
                      Text(
                        _nameOf(context, index),
                        maxLines: 1,
                        style: AppText.muted(context).copyWith(
                          fontSize: 13,
                          height: 1.2,
                          fontWeight: index == 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
