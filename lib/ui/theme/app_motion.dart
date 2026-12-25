import 'package:material_ui/material_ui.dart';

class AppMotion {
  const AppMotion._();

  static const Curve arrive = Cubic(0.23, 1, 0.32, 1);
  static const Curve travel = Cubic(0.77, 0, 0.175, 1);

  static const Duration none = Duration.zero;
  static const Duration touch = Duration(milliseconds: 120);
  static const Duration hover = Duration(milliseconds: 170);
  static const Duration change = Duration(milliseconds: 240);
  static const Duration page = Duration(milliseconds: 300);
  static const Duration grow = Duration(milliseconds: 700);
}

class PaperPageTransitions extends PageTransitionsBuilder {
  const PaperPageTransitions();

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
    return _ArrivingPage(animation: animation, child: child);
  }
}

class _ArrivingPage extends StatefulWidget {
  const _ArrivingPage({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  State<_ArrivingPage> createState() {
    return _ArrivingPageState();
  }
}

class _ArrivingPageState extends State<_ArrivingPage> {
  static const double _rise = 26;

  late CurvedAnimation _place;
  late CurvedAnimation _shade;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(_ArrivingPage previous) {
    super.didUpdateWidget(previous);
    if (previous.animation != widget.animation) {
      _forget();
      _follow();
    }
  }

  @override
  void dispose() {
    _forget();
    super.dispose();
  }

  void _follow() {
    _place = CurvedAnimation(
      parent: widget.animation,
      curve: AppMotion.arrive,
      reverseCurve: Curves.easeIn,
    );
    _shade = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0, 0.6, curve: Curves.easeOut),
      reverseCurve: Curves.easeIn,
    );
  }

  void _forget() {
    _place.dispose();
    _shade.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _shade,
      child: AnimatedBuilder(
        animation: _place,
        child: widget.child,
        builder: (context, page) {
          return Transform.translate(
            offset: Offset(0, _rise * (1 - _place.value)),
            child: page,
          );
        },
      ),
    );
  }
}
