import 'package:material_ui/material_ui.dart';

import '../../domain/study_settings.dart';
import '../scene/sea_look.dart';
import '../scene/sea_scene.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({
    super.key,
    required this.selected,
    required this.onSelect,
    this.height = 132,
  });

  final AppTheme selected;
  final ValueChanged<AppTheme> onSelect;
  final double height;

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
              height: height,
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
    required this.height,
    required this.onPressed,
  });

  final String title;
  final Palette preview;
  final bool selected;
  final double height;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: selected ? palette.accent : palette.track,
          width: selected ? 4 : 1,
        ),
      ),
      child: Pressable(
        onPressed: onPressed,
        color: preview.background,
        radius: 26,
        selected: selected,
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                child: TickerMode(
                  enabled: false,
                  child: SeaScene(
                    height: height,
                    look: SeaLook.of(preview, _noon),
                    textWidth: 0,
                    boatShare: 0.34,
                    child: const SizedBox(),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: preview.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    title,
                    style: AppText.body(context).copyWith(
                      height: 1.2,
                      fontWeight: FontWeight.w500,
                      color: preview.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static final DateTime _noon = DateTime(2026, 6, 1, 12);
}
