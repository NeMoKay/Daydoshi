import 'stroke_matcher.dart';
import 'strokes.dart';

enum StrokeVerdict { accepted, reversed, rejected }

class WritingExercise {
  WritingExercise({
    required this.characters,
    required bool startsWithOutline,
    this.matcher = const StrokeMatcher(),
  }) : _tracing = startsWithOutline;

  static const int missesBeforeHint = 3;

  final List<CharacterStrokes> characters;
  final StrokeMatcher matcher;

  bool _tracing;
  bool _hinted = false;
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
    return _hinted || _misses >= missesBeforeHint;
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

  StrokeVerdict submit(List<StrokePoint> drawn) {
    if (isStageComplete || isCharacterComplete) {
      return StrokeVerdict.rejected;
    }
    final matched = matcher.matches(
      drawn: drawn,
      character: shownCharacter,
      strokeIndex: _strokeIndex,
      outlineVisible: showsOutline,
    );
    if (matched) {
      _strokeIndex += 1;
      _misses = 0;
      return StrokeVerdict.accepted;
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
  }

  void showHint() {
    _hinted = true;
  }

  void clear() {
    _characterIndex = 0;
    _strokeIndex = 0;
    _misses = 0;
  }
}
