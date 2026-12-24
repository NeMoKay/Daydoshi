import 'package:material_ui/material_ui.dart';

class FadingScroll extends StatelessWidget {
  const FadingScroll({
    super.key,
    required this.color,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.fade = 22,
  });

  final Color color;
  final Widget child;
  final EdgeInsets padding;
  final double fade;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(padding: padding, child: child),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: fade,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withValues(alpha: 0), color],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
