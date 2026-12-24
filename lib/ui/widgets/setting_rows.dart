import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'dialogs.dart';
import 'pressable.dart';

class SettingSection extends StatelessWidget {
  const SettingSection({
    super.key,
    required this.title,
    required this.child,
    this.note,
  });

  static const double _titleWidth = 236;

  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final details = note;
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _titleWidth,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 16, 26, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: AppText.heading(context)),
                  ),
                  if (details != null) ...[
                    const SizedBox(height: 6),
                    Text(details, style: AppText.muted(context)),
                  ],
                ],
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class SettingBlock extends StatelessWidget {
  const SettingBlock({
    super.key,
    required this.children,
    this.depth = PaperDepth.card,
  });

  final List<Widget> children;
  final PaperDepth depth;

  @override
  Widget build(BuildContext context) {
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (depth == PaperDepth.flat) {
      return rows;
    }
    return PaperSheet(
      depth: depth,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
      child: rows,
    );
  }
}

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.title,
    required this.trailing,
    this.description,
  });

  final String title;
  final String? description;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final details = description;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.body(context)),
                  if (details != null)
                    Text(details, style: AppText.muted(context)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          trailing,
        ],
      ),
    );
  }
}

class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
  });

  final String title;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return MergeSemantics(
      child: SettingRow(
        title: title,
        description: description,
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: palette.onStrong,
          activeTrackColor: palette.strong,
          inactiveThumbColor: palette.surface,
          inactiveTrackColor: palette.track,
          trackOutlineColor: WidgetStatePropertyAll(
            palette.track.withValues(alpha: 0),
          ),
          thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        ),
      ),
    );
  }
}

class SettingChoice<T> extends StatelessWidget {
  const SettingChoice({
    super.key,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.description,
  });

  final String title;
  final String? description;
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  Future<void> _choose(BuildContext context) async {
    final chosen = await chooseOption<T>(
      context,
      title: title,
      options: options,
      selected: selected,
    );
    if (chosen != null) {
      onSelected(chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return SettingRow(
      title: title,
      description: description,
      trailing: Pressable(
        semanticLabel: '$title: ${options[selected]}',
        color: palette.surfaceMuted,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
        onPressed: () {
          _choose(context);
        },
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(options[selected] ?? '', style: AppText.body(context)),
              const SizedBox(width: 8),
              Icon(AppIcons.caretRight, size: 16, color: palette.text),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingAction extends StatelessWidget {
  const SettingAction({
    super.key,
    required this.title,
    required this.icon,
    required this.onPressed,
    this.description,
    this.dangerous = false,
  });

  final String title;
  final String? description;
  final IconData icon;
  final VoidCallback onPressed;
  final bool dangerous;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = dangerous ? palette.danger : palette.text;
    final details = description;
    return Pressable(
      color: palette.surface,
      radius: 18,
      padding: const EdgeInsets.symmetric(vertical: 12),
      onPressed: onPressed,
      child: Row(
        children: [
          Icon(icon, size: 24, color: color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.body(context).copyWith(color: color),
                ),
                if (details != null)
                  Text(details, style: AppText.muted(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
