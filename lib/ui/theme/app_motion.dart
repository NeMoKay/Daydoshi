import 'package:material_ui/material_ui.dart';

class AppMotion {
  const AppMotion._();

  static const Curve arrive = Cubic(0.23, 1, 0.32, 1);
  static const Curve travel = Cubic(0.77, 0, 0.175, 1);

  static const Duration touch = Duration(milliseconds: 120);
  static const Duration hover = Duration(milliseconds: 170);
  static const Duration change = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 300);
  static const Duration grow = Duration(milliseconds: 700);
}

class PaperPageTransitions extends PageTransitionsBuilder {
  const PaperPageTransitions();

  static const double _rise = 26;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final arriving = CurvedAnimation(
      parent: animation,
      curve: AppMotion.arrive,
      reverseCurve: Curves.easeIn,
    );
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(0, 0.6, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      ),
      child: AnimatedBuilder(
        animation: arriving,
        child: child,
        builder: (context, page) {
          return Transform.translate(
            offset: Offset(0, _rise * (1 - arriving.value)),
            child: page,
          );
        },
      ),
    );
  }
}
