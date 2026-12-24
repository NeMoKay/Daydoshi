import 'dart:async';

import 'package:material_ui/material_ui.dart';

class SeaClock extends ChangeNotifier {
  static const Duration beat = Duration(milliseconds: 33);
  static const double _step = 0.033;
  static const double _calmAfter = 45;
  static const double _easing = 0.05;

  Timer? _timer;
  double _seconds = 0;
  double _speed = 1;
  double _quiet = 0;
  bool _awake = true;
  Offset _pointer = Offset.zero;
  Offset _target = Offset.zero;

  double get seconds {
    return _seconds;
  }

  Offset get pointer {
    return _pointer;
  }

  bool get isRunning {
    return _timer != null;
  }

  set awake(bool value) {
    _awake = value;
    if (value) {
      stir();
    } else {
      _stop();
    }
  }

  void look(Offset target) {
    _target = target;
    stir();
  }

  void stir() {
    _quiet = 0;
    _start();
  }

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _start();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) {
      _stop();
    }
  }

  void _start() {
    if (_timer == null && _awake && hasListeners) {
      _timer = Timer.periodic(beat, (timer) {
        _tick();
      });
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    _quiet += _step;
    final wanted = _quiet > _calmAfter ? 0.0 : 1.0;
    _speed += (wanted - _speed) * _easing;
    _seconds += _step * _speed;
    _pointer += (_target - _pointer) * _easing;
    notifyListeners();
    if (wanted == 0 && _speed < 0.02) {
      _stop();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}

class SeaClockScope extends StatefulWidget {
  const SeaClockScope({super.key, required this.moves, required this.child});

  final bool moves;
  final Widget child;

  static SeaClock? of(BuildContext context) {
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    final scope = context.dependOnInheritedWidgetOfExactType<_SeaClock>();
    if (still || scope == null || !scope.moves) {
      return null;
    }
    return scope.clock;
  }

  @override
  State<SeaClockScope> createState() {
    return _SeaClockScopeState();
  }
}

class _SeaClockScopeState extends State<SeaClockScope> {
  final SeaClock _clock = SeaClock();
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onStateChange: (state) {
      _clock.awake = state == AppLifecycleState.resumed;
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _look(PointerEvent event) {
    final size = MediaQuery.sizeOf(context);
    if (size.isEmpty) {
      return;
    }
    _clock.look(
      Offset(
        event.position.dx / size.width * 2 - 1,
        event.position.dy / size.height * 2 - 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: _look,
      onPointerDown: _look,
      child: _SeaClock(clock: _clock, moves: widget.moves, child: widget.child),
    );
  }
}

class _SeaClock extends InheritedWidget {
  const _SeaClock({
    required this.clock,
    required this.moves,
    required super.child,
  });

  final SeaClock clock;
  final bool moves;

  @override
  bool updateShouldNotify(_SeaClock previous) {
    return previous.moves != moves || previous.clock != clock;
  }
}
