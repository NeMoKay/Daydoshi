import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/spoken_phrase.dart';
import '../../domain/word.dart';
import '../../domain/word_example.dart';
import '../speaking/phrase_dialog.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'copy_button.dart';
import 'pressable.dart';
import 'sound_button.dart';

class ExampleMask {
  const ExampleMask({
    this.word = false,
    this.pinyin = false,
    this.translation = false,
  });

  static const ExampleMask none = ExampleMask();

  final bool word;
  final bool pinyin;
  final bool translation;

  bool get hidesSomething {
    return word || pinyin || translation;
  }
}

class ExampleCard extends StatefulWidget {
  const ExampleCard({
    super.key,
    required this.example,
    required this.word,
    this.mask = ExampleMask.none,
  });

  final WordExample example;
  final Word word;
  final ExampleMask mask;

  @override
  State<ExampleCard> createState() {
    return _ExampleCardState();
  }
}

class _ExampleCardState extends State<ExampleCard> {
  bool _opened = false;

  void _open() {
    setState(() {
      _opened = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final example = widget.example;
    final mask = _opened ? ExampleMask.none : widget.mask;
    final showsPinyin = StudyScope.of(context).settings.showsExamplePinyin;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: mask.hidesSomething ? _open : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.cardMark, width: 1.4),
        ),
        child: Row(
          children: [
            Expanded(
              child: _Selectable(
                enabled: !mask.hidesSomething,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      children: [
                        for (final part in example.parts)
                          _Piece(
                            text: part,
                            style: AppText.hanzi(context, size: 25),
                            marked: part == widget.word.hanzi,
                            hidden: mask.word && part == widget.word.hanzi,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _Phrase(
                      text: example.translation,
                      style: AppText.body(context),
                      hidden: mask.translation,
                    ),
                    if (showsPinyin) ...[
                      const SizedBox(height: 2),
                      _Phrase(
                        text: example.pinyin,
                        style: AppText.pinyin(
                          context,
                          size: 15,
                        ).copyWith(color: palette.textMuted),
                        hidden: mask.pinyin,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            CopyButton(text: example.chinese),
            const SizedBox(width: 8),
            if (!mask.hidesSomething) SpeakButton(example: example),
            SoundButton.round(asset: SpeechAssets.example(example), size: 38),
          ],
        ),
      ),
    );
  }
}

class SpeakButton extends StatelessWidget {
  const SpeakButton({super.key, required this.example});

  final WordExample example;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final phrase = SpokenPhrase.read(example.chinese, example.pinyin);
    if (phrase == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: RoundIconButton(
        icon: AppIcons.microphone,
        tooltip: 'Сказать фразу',
        size: 38,
        color: palette.surfaceMuted,
        foreground: palette.text,
        onPressed: () {
          showPhraseDialog(
            context,
            phrase: phrase,
            translation: example.translation,
            topic: '${example.wordId}',
            asset: SpeechAssets.example(example),
          );
        },
      ),
    );
  }
}

class _Selectable extends StatelessWidget {
  const _Selectable({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return child;
    }
    return SelectionArea(child: child);
  }
}

class _Phrase extends StatelessWidget {
  const _Phrase({
    required this.text,
    required this.style,
    required this.hidden,
  });

  final String text;
  final TextStyle style;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    if (!hidden) {
      return Text(text, style: style);
    }
    return Semantics(
      label: 'Скрыто, нажмите, чтобы открыть',
      excludeSemantics: true,
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (final part in text.split(' '))
            _Piece(text: part, style: style, marked: true, hidden: true),
        ],
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({
    required this.text,
    required this.style,
    required this.marked,
    required this.hidden,
  });

  final String text;
  final TextStyle style;
  final bool marked;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: hidden ? style.copyWith(color: Colors.transparent) : style,
    );
    if (!marked) {
      return label;
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.of(context).cardMark,
        borderRadius: BorderRadius.circular(18),
      ),
      child: label,
    );
  }
}
