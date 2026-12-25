import 'stroke_matcher.dart';
import 'strokes.dart';

enum StrokeVerdict { accepted, reversed, rejected, hinted }

class WritingExercise {
  WritingExercise({
    required this.characters,
    required bool startsWithOutline,
    this.matcher = const StrokeMatcher(),
  }) : _tracing = startsWithOutline;

  static const int missesBeforeHint = 3;
  static const double _tapSize = 36;

  final List<CharacterStrokes> characters;
  final StrokeMatcher matcher;

  bool _tracing;
  bool _hinted = false;
  bool _strokeHinted = false;
  int _characterIndex = 0;
  int _strokeIndex = 0;
  int _misses = 0;
  int _mistakes = 0;

  bool get isTracing {
    return _tracing;
  }

  int get characterIndex {
    return _characterIndex;
  }

  int get strokeIndex {
    return _strokeIndex;
  }

  int get mistakes {
    return _mistakes;
  }

  bool get isStageComplete {
    return _characterIndex >= characters.length;
  }

  bool get isComplete {
    return isStageComplete && !_tracing;
  }

  bool get showsOutline {
    return _tracing || _hinted;
  }

  bool get showsNextStroke {
    return _hinted || _strokeHinted || _misses >= missesBeforeHint;
  }

  CharacterStrokes get shownCharacter {
    if (isStageComplete) {
      return characters.last;
    }
    return characters[_characterIndex];
  }

  int get shownStrokes {
    if (isStageComplete) {
      return characters.last.length;
    }
    return _strokeIndex;
  }

  bool get isCharacterComplete {
    return !isStageComplete && _strokeIndex >= shownCharacter.length;
  }

  static bool isTap(List<StrokePoint> drawn) {
    return drawn.every((point) {
      return point.distanceTo(drawn.first) < _tapSize;
    });
  }

  bool accepts(List<StrokePoint> drawn) {
    if (isStageComplete || isCharacterComplete) {
      return false;
    }
    return matcher.matches(
      drawn: drawn,
      character: shownCharacter,
      strokeIndex: _strokeIndex,
      outlineVisible: showsOutline,
    );
  }

  StrokeVerdict submit(List<StrokePoint> drawn) {
    if (isStageComplete || isCharacterComplete) {
      return StrokeVerdict.rejected;
    }
    if (accepts(drawn)) {
      _strokeIndex += 1;
      _misses = 0;
      _strokeHinted = false;
      return StrokeVerdict.accepted;
    }
    if (isTap(drawn)) {
      _showMore();
      return StrokeVerdict.hinted;
    }
    _misses += 1;
    _mistakes += 1;
    final reversed = matcher.isReversed(
      drawn: drawn,
      character: shownCharacter,
      strokeIndex: _strokeIndex,
      outlineVisible: showsOutline,
    );
    return reversed ? StrokeVerdict.reversed : StrokeVerdict.rejected;
  }

  void _showMore() {
    if (showsNextStroke) {
      _hinted = true;
    } else {
      _strokeHinted = true;
    }
  }

  void nextCharacter() {
    if (!isCharacterComplete) {
      return;
    }
    _characterIndex += 1;
    _strokeIndex = 0;
    _hinted = false;
  }

  void writeFromMemory() {
    _tracing = false;
    _characterIndex = 0;
    _strokeIndex = 0;
    _misses = 0;
    _hinted = false;
    _strokeHinted = false;
  }

  void showHint() {
    _hinted = true;
  }

  void clear() {
    _characterIndex = 0;
    _strokeIndex = 0;
    _misses = 0;
    _strokeHinted = false;
  }
}
