import 'package:material_ui/material_ui.dart';

import '../../domain/word.dart';
import '../theme/palette.dart';

class LevelBadge extends StatelessWidget {
  const LevelBadge({super.key, required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        Word.levelName(level),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: palette.textMuted,
        ),
      ),
    );
  }
}
