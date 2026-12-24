import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/syllable.dart';
import '../../domain/tone_exercise.dart';
import '../../domain/word.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/hanzi_tiles.dart';
import '../widgets/pressable.dart';
import '../widgets/sound_button.dart';
import '../widgets/tone_shape.dart';

String toneTitle(int tone) {
  switch (tone) {
    case 1:
      return 'ровный';
    case 2:
      return 'вверх';
    case 3:
      return 'вниз-вверх';
    case 4:
      return 'вниз';
    default:
      return 'нейтральный';
  }
}

String joined(List<Syllable> syllables) {
  return syllables
      .map((syllable) {
        return syllable.text;
      })
      .join(' ');
}

class ToneCard extends StatelessWidget {
  const ToneCard({
    super.key,
    required this.word,
    required this.exercise,
    required this.onChoose,
    required this.onReturn,
  });

  final Word word;
  final ToneExercise exercise;
  final ValueChanged<int> onChoose;
  final ValueChanged<int> onReturn;

  String get _message {
    if (!exercise.isComplete) {
      return 'Какой тон ты слышишь?';
    }
    final spoken = exercise.changesInSpeech
        ? ' В речи звучит как ${joined(exercise.spoken)}.'
        : '';
    if (exercise.mistakes == 0) {
      return 'Верно!$spoken';
    }
    return 'Правильно: ${joined(exercise.syllables)}.$spoken';
  }

  @override
  Widget build(BuildContext context) {
    final asset = SpeechAssets.word(word);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  HanziTiles(word: word, cell: 112),
                  const SizedBox(height: 8),
                  AnimatedOpacity(
                    opacity: exercise.isComplete ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: ExcludeSemantics(
                      excluding: !exercise.isComplete,
                      child: Text(word.gloss, style: AppText.body(context)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (
                        var index = 0;
                        index < exercise.syllables.length;
                        index += 1
                      )
                        _ToneSlot(
                          exercise: exercise,
                          index: index,
                          onReturn: onReturn,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (asset != null) SoundButton.round(asset: asset, size: 52),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _message,
            textAlign: TextAlign.center,
            style: AppText.body(context),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final tone in ToneExercise.tones)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ToneButton(
                      tone: tone,
                      onPressed: exercise.isComplete
                          ? null
                          : () {
                              onChoose(tone);
                            },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToneSlot extends StatelessWidget {
  const _ToneSlot({
    required this.exercise,
    required this.index,
    required this.onReturn,
  });

  final ToneExercise exercise;
  final int index;
  final ValueChanged<int> onReturn;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final syllable = exercise.syllables[index];
    final chosen = exercise.chosenAt(index);
    final complete = exercise.isComplete;
    final right = complete && exercise.isRight(index);
    final active = !complete && exercise.index == index;
    final shown = complete ? syllable.tone : chosen;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        children: [
          Pressable(
            semanticLabel: shown == null
                ? syllable.plain
                : '${syllable.plain}, ${toneTitle(shown)}',
            color: active ? palette.surfaceMuted : Colors.transparent,
            radius: 22,
            onPressed: chosen == null || complete
                ? null
                : () {
                    onReturn(index);
                  },
            child: Container(
              constraints: const BoxConstraints(minWidth: 104),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  SizedBox(
                    height: 32,
                    child: shown == null
                        ? null
                        : ToneShape(
                            tone: shown,
                            color: palette.toneColor(shown),
                            size: const Size(46, 32),
                          ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    shown == null
                        ? syllable.copyWith(tone: Syllable.neutralTone).text
                        : syllable.copyWith(tone: shown).text,
                    style: AppText.pinyin(context, size: 30).copyWith(
                      color: shown == null
                          ? palette.text
                          : palette.toneColor(shown),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 26,
            child: complete
                ? Row(
                    children: [
                      Icon(
                        right ? AppIcons.check : AppIcons.x,
                        size: 18,
                        color: palette.text,
                      ),
                      if (!right) ...[
                        const SizedBox(width: 6),
                        Text(
                          'твой: ${toneTitle(chosen!)}',
                          style: AppText.muted(context)
                              .copyWith(color: palette.text),
                        ),
                      ],
                    ],
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class ToneButton extends StatelessWidget {
  const ToneButton({super.key, required this.tone, required this.onPressed});

  final int tone;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return AnimatedOpacity(
      opacity: onPressed == null ? 0.45 : 1,
      duration: const Duration(milliseconds: 160),
      child: Pressable(
        semanticLabel: 'Тон $tone, ${toneTitle(tone)}',
        color: Color.lerp(
          palette.card,
          palette.toneColor(tone),
          palette.isDaydoshi ? 0.2 : 0.13,
        )!,
        radius: 22,
        depth: PaperDepth.low,
        onPressed: onPressed,
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        child: ExcludeSemantics(
          child: Column(
            children: [
              ToneShape(tone: tone, color: palette.toneColor(tone)),
              const SizedBox(height: 6),
              Text('$tone', style: AppText.title(context)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  toneTitle(tone),
                  style: AppText.muted(context).copyWith(fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
