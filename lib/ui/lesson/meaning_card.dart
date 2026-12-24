import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/word.dart';
import '../theme/app_theme_data.dart';
import '../widgets/copy_button.dart';
import '../widgets/hanzi_tiles.dart';
import '../widgets/neutral_note.dart';
import '../widgets/sound_button.dart';
import '../widgets/toned_pinyin.dart';

class LessonCardText extends StatelessWidget {
  const LessonCardText({
    super.key,
    required this.word,
    required this.showsHanzi,
    required this.showsGloss,
    required this.showsPinyin,
    this.glossFirst = false,
    this.hint = '',
  });

  static const double _copySize = 38;
  static const Map<int, double> _cells = {1: 196, 2: 172, 3: 156};
  static const double _smallCell = 148;
  static const double _glossFirstCell = 124;

  final Word word;
  final bool showsHanzi;
  final bool showsGloss;
  final bool showsPinyin;
  final bool glossFirst;
  final String hint;

  double get _cell {
    if (glossFirst) {
      return _glossFirstCell;
    }
    return _cells[word.characters.length] ?? _smallCell;
  }

  @override
  Widget build(BuildContext context) {
    final hanzi = _Revealed(
      visible: showsHanzi,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: HanziTiles(word: word, cell: _cell),
      ),
    );
    final gloss = _Revealed(
      visible: showsGloss,
      child: Text(
        word.gloss,
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: AppText.title(context)
            .copyWith(fontSize: 25, fontWeight: FontWeight.w500),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      children: [
                        if (glossFirst) gloss else hanzi,
                        const SizedBox(height: 22),
                        if (glossFirst) hanzi else gloss,
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Row(
            children: [
              const SizedBox(width: _copySize),
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (hint.isNotEmpty)
                      _Revealed(
                        visible: !showsPinyin,
                        child: Text(
                          hint,
                          textAlign: TextAlign.center,
                          style: AppText.muted(context).copyWith(fontSize: 16),
                        ),
                      ),
                    _Revealed(
                      visible: showsPinyin,
                      child: Column(
                        children: [
                          WordSound(word: word, size: 28),
                          NeutralNote(word: word),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _Revealed(
                visible: showsHanzi,
                child: CopyButton(
                  text: word.hanzi,
                  tooltip: 'Скопировать слово',
                  size: _copySize,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class WordSound extends StatelessWidget {
  const WordSound({super.key, required this.word, this.size = 18, this.label});

  final Word word;
  final double size;
  final Widget? label;

  @override
  Widget build(BuildContext context) {
    final text =
        label ??
        TonedPinyin(
          pinyin: word.pinyin,
          size: size,
          count: word.characters.length,
        );
    final asset = SpeechAssets.word(word);
    if (asset == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: text,
      );
    }
    return SoundButton.inline(asset: asset, size: size * 0.8, label: text);
  }
}

class _Revealed extends StatelessWidget {
  const _Revealed({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 220),
          child: child,
        ),
      ),
    );
  }
}
