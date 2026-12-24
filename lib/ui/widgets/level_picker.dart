import 'package:material_ui/material_ui.dart';

import 'pressable.dart';

class LevelPicker extends StatelessWidget {
  const LevelPicker({
    super.key,
    required this.levels,
    required this.selected,
    required this.onSelect,
    this.zeroLabel = 'С нуля',
  });

  final List<int> levels;
  final int selected;
  final ValueChanged<int> onSelect;
  final String zeroLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final level in levels)
          ChoicePill(
            label: level == 0 ? zeroLabel : 'HSK $level',
            selected: level == selected,
            onPressed: () {
              onSelect(level);
            },
          ),
      ],
    );
  }
}
