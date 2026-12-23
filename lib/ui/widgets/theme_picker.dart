import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final AppTheme selected;
  final ValueChanged<AppTheme> onSelect;

  String _title(AppTheme theme) {
    switch (theme) {
      case AppTheme.mint:
        return 'Мятная';
      case AppTheme.daydoshi:
        return 'Красно-чёрная';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final theme in AppTheme.values) ...[
          Expanded(
            child: _ThemeCard(
              title: _title(theme),
              preview: Palette.forTheme(theme),
              selected: theme == selected,
              onPressed: () {
                onSelect(theme);
              },
            ),
          ),
          if (theme != AppTheme.values.last) const SizedBox(width: 14),
        ],
      ],
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.title,
    required this.preview,
    required this.selected,
    required this.onPressed,
  });

  final String title;
  final Palette preview;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected ? palette.accent : palette.track,
          width: selected ? 3 : 1,
        ),
      ),
      child: Pressable(
        onPressed: onPressed,
        color: preview.background,
        selected: selected,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (final color in [
                  preview.header,
                  preview.accent,
                  preview.highlight,
                  preview.surface,
                ])
                  Container(
                    width: 26,
                    height: 26,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppText.title(context)
                  .copyWith(fontSize: 15, color: preview.text),
            ),
          ],
        ),
      ),
    );
  }
}
