import 'package:material_ui/material_ui.dart';

import 'palette.dart';

enum PaperDepth { flat, low, card, lifted, floating }

class PaperShadow {
  const PaperShadow._();

  static List<BoxShadow> of(Palette palette, PaperDepth depth) {
    BoxShadow shadow(double share, double blur, double drop, double spread) {
      return BoxShadow(
        color: palette.shade.withValues(alpha: palette.shadeStrength * share),
        blurRadius: blur,
        offset: Offset(0, drop),
        spreadRadius: spread,
      );
    }

    switch (depth) {
      case PaperDepth.flat:
        return const [];
      case PaperDepth.low:
        return [shadow(0.55, 2, 1, 0), shadow(0.6, 10, 4, -2)];
      case PaperDepth.card:
        return [shadow(0.5, 2, 1, 0), shadow(1, 26, 12, -8)];
      case PaperDepth.lifted:
        return [shadow(0.5, 4, 2, 0), shadow(1.5, 40, 22, -10)];
      case PaperDepth.floating:
        return [shadow(0.7, 6, 3, 0), shadow(2, 64, 32, -14)];
    }
  }
}

class PaperSheet extends StatelessWidget {
  const PaperSheet({
    super.key,
    required this.child,
    this.color,
    this.radius = 28,
    this.depth = PaperDepth.card,
    this.padding = EdgeInsets.zero,
    this.clips = false,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final PaperDepth depth;
  final EdgeInsetsGeometry padding;
  final bool clips;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      padding: padding,
      clipBehavior: clips ? Clip.antiAlias : Clip.none,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: PaperShadow.of(palette, depth),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: palette.rim),
      ),
      child: child,
    );
  }
}
