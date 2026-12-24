import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';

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
    this.depth = PaperDepth.flat,
    this.onHover,
  });

  final VoidCallback? onPressed;
  final Color color;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final bool? selected;
  final bool autofocus;
  final PaperDepth depth;
  final ValueChanged<bool>? onHover;

  @override
  State<Pressable> createState() {
    return _PressableState();
  }
}

class _PressableState extends State<Pressable> {
  static const double _lift = 4;

  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  bool get _raised {
    return _hovered && !_pressed && widget.onPressed != null;
  }

  PaperDepth get _depth {
    if (!_raised) {
      return widget.depth;
    }
    switch (widget.depth) {
      case PaperDepth.flat:
        return PaperDepth.flat;
      case PaperDepth.low:
        return PaperDepth.card;
      case PaperDepth.card:
      case PaperDepth.lifted:
      case PaperDepth.floating:
        return PaperDepth.lifted;
    }
  }

  double get _rise {
    if (!_raised || widget.depth == PaperDepth.flat) {
      return 0;
    }
    return widget.depth == PaperDepth.low ? _lift / 2 : _lift;
  }

  void _hover(bool value) {
    widget.onHover?.call(value);
    setState(() {
      _hovered = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final corners = BorderRadius.circular(widget.radius);
    final shape = RoundedRectangleBorder(borderRadius: corners);
    final paper = Material(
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
        onFocusChange: (value) {
          setState(() {
            _focused = value;
          });
        },
        hoverColor: palette.text.withValues(alpha: 0.05),
        focusColor: Colors.transparent,
        highlightColor: palette.text.withValues(alpha: 0.05),
        splashFactory: NoSplash.splashFactory,
        customBorder: shape,
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      selected: widget.selected,
      child: MouseRegion(
        onEnter: (event) {
          _hover(true);
        },
        onExit: (event) {
          _hover(false);
        },
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: AppMotion.touch,
          curve: AppMotion.arrive,
          child: AnimatedContainer(
            duration: AppMotion.hover,
            curve: AppMotion.arrive,
            transform: Matrix4.translationValues(0, -_rise, 0),
            decoration: BoxDecoration(
              borderRadius: corners,
              boxShadow: PaperShadow.of(palette, _depth),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: corners,
              border: Border.all(
                color: _focused
                    ? palette.highlight
                    : widget.depth == PaperDepth.flat
                    ? palette.rim.withValues(alpha: 0)
                    : palette.rim,
                width: _focused ? 3 : 1,
              ),
            ),
            child: paper,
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
      depth: PaperDepth.low,
      autofocus: autofocus,
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: 20, vertical: 11)
          : const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 18 : 21, color: foreground),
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
    this.depth = PaperDepth.low,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final Color foreground;
  final double size;
  final PaperDepth depth;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Pressable(
        onPressed: onPressed,
        color: color,
        radius: size / 2,
        depth: depth,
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
