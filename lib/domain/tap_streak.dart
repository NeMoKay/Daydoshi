class TapStreak {
  TapStreak({
    required this.goal,
    this.pause = const Duration(milliseconds: 700),
    this._now = DateTime.now,
  });

  final int goal;
  final Duration pause;
  final DateTime Function() _now;
  DateTime? _last;
  int _count = 0;

  bool tap() {
    final now = _now();
    final last = _last;
    final continues = last != null && now.difference(last) <= pause;
    _count = continues ? _count + 1 : 1;
    _last = now;
    if (_count < goal) {
      return false;
    }
    _count = 0;
    _last = null;
    return true;
  }
}
