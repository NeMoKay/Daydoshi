import 'package:material_ui/material_ui.dart';

import '../theme/palette.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onPressed,
    required this.color,
    required this.child,
    this.radius = 24,
    this.padding = EdgeInsets.zero,
    this.semanticLabel,
    this.selected,
    this.autofocus = false,
  });

  final VoidCallback? onPressed;
  final Color color;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final bool? selected;
  final bool autofocus;

  @override
  State<Pressable> createState() {
    return _PressableState();
  }
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(widget.radius),
    );
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      selected: widget.selected,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: widget.color,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            autofocus: widget.autofocus,
            onTap: widget.onPressed,
            onHighlightChanged: (value) {
              setState(() {
                _pressed = value;
              });
            },
            hoverColor: palette.text.withValues(alpha: 0.05),
            focusColor: palette.text.withValues(alpha: 0.10),
            splashFactory: NoSplash.splashFactory,
            customBorder: shape,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.color,
    required this.foreground,
    this.icon,
    this.autofocus = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final IconData? icon;
  final bool autofocus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      color: color,
      radius: 28,
      autofocus: autofocus,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 20, vertical: 11)
          : const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 16 : 20, color: foreground),
            const SizedBox(width: 10),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.color,
    required this.foreground,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Pressable(
        onPressed: onPressed,
        color: color,
        radius: size / 2,
        semanticLabel: tooltip,
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: size * 0.5, color: foreground),
        ),
      ),
    );
  }
}

class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      onPressed: onPressed,
      color: selected ? palette.strong : palette.surface,
      radius: 20,
      selected: selected,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: selected ? palette.onStrong : palette.text,
        ),
      ),
    );
  }
}
