import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class GoalStepper extends StatelessWidget {
  const GoalStepper({super.key, required this.goal, required this.onChanged});

  final int goal;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoundIconButton(
          icon: AppIcons.minus,
          tooltip: 'Меньше слов в день',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: goal <= StudySettings.minimumGoal
              ? null
              : () {
                  onChanged(goal - 1);
                },
        ),
        SizedBox(
          width: 64,
          child: Text(
            '$goal',
            textAlign: TextAlign.center,
            style: AppText.title(context).copyWith(fontSize: 22),
          ),
        ),
        RoundIconButton(
          icon: AppIcons.plus,
          tooltip: 'Больше слов в день',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: goal >= StudySettings.maximumGoal
              ? null
              : () {
                  onChanged(goal + 1);
                },
        ),
      ],
    );
  }
}
