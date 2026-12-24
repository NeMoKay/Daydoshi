import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/duo_icon.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'pressable.dart';

class SunButton extends StatelessWidget {
  const SunButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      color: palette.highlight,
      radius: 32,
      depth: PaperDepth.lifted,
      padding: const EdgeInsets.fromLTRB(28, 19, 34, 19),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DuoIcon(
            DuoIcons.lightning,
            size: 26,
            color: palette.onHighlight,
            fill: Colors.white.withValues(alpha: 0.8),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: AppText.display(
              context,
              size: 20,
            ).copyWith(color: palette.onHighlight),
          ),
        ],
      ),
    );
  }
}
