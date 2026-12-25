import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/progress_book.dart';
import '../../domain/spoken_phrase.dart';
import '../../domain/word.dart';
import '../lesson/meaning_card.dart';
import '../speaking/phrase_dialog.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'copy_button.dart';
import 'example_card.dart';
import 'level_badge.dart';
import 'list_actions.dart';
import 'neutral_note.dart';
import 'pressable.dart';
import 'sign_breakdown_section.dart';
import 'word_cover.dart';
import 'writing_practice.dart';

String statusTitle(WordStatus status) {
  switch (status) {
    case WordStatus.fresh:
      return 'новое';
    case WordStatus.learning:
      return 'изучаю';
    case WordStatus.learned:
      return 'выучено';
    case WordStatus.known:
      return 'знаю';
  }
}

class StudyWordPanel extends StatelessWidget {
  const StudyWordPanel({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final status = controller.statusOf(word);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            WordSound(word: word, size: 20),
            if (!word.isOwn) LevelBadge(level: word.level),
            Text(statusTitle(status), style: AppText.muted(context)),
          ],
        ),
        NeutralNote(word: word),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SelectableText(word.gloss, style: AppText.title(context)),
        ),
        const SizedBox(height: 18),
        WordButtons(word: word),
        const SizedBox(height: 20),
        SignBreakdownSection(word: word),
        for (final example in controller.examplesFor(word))
          ExampleCard(example: example, word: word),
      ],
    );
  }
}

class WordButtons extends StatelessWidget {
  const WordButtons({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final status = controller.statusOf(word);
    final characters = controller.strokesOf(word);
    final spoken = SpokenPhrase.read(word.hanzi, word.pinyin);
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        PillButton(
          label: 'В список',
          icon: AppIcons.plus,
          color: palette.surfaceMuted,
          foreground: palette.text,
          compact: true,
          onPressed: () {
            addWordToList(context, word);
          },
        ),
        if (characters.isNotEmpty)
          PillButton(
            label: 'Написать',
            icon: AppIcons.scribbleLoop,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              showWritingPractice(context, characters);
            },
          ),
        if (spoken != null)
          PillButton(
            label: 'Сказать',
            icon: AppIcons.microphone,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              showPhraseDialog(
                context,
                phrase: spoken,
                translation: word.gloss,
                title: 'Скажи слово',
                invitation: 'Сказать слово',
                asset: SpeechAssets.word(word),
              );
            },
          ),
        if (status == WordStatus.known)
          PillButton(
            label: 'Вернуть в изучение',
            icon: AppIcons.arrowCounterClockwise,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              controller.setKnown(word, known: false);
            },
          ),
        if (status == WordStatus.fresh || status == WordStatus.learning)
          PillButton(
            label: 'Уже знаю',
            icon: AppIcons.check,
            color: palette.surfaceMuted,
            foreground: palette.text,
            compact: true,
            onPressed: () {
              controller.setKnown(word, known: true);
            },
          ),
      ],
    );
  }
}

Future<void> showWordDialog(BuildContext context, Word word) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _WordDialog(word: word);
    },
  );
}

class _WordDialog extends StatelessWidget {
  const _WordDialog({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WordCover(
                word: word,
                actions: [
                  CopyButton(
                    text: word.hanzi,
                    tooltip: 'Скопировать слово',
                    size: 44,
                    color: palette.surface,
                  ),
                  const SizedBox(width: 8),
                  RoundIconButton(
                    icon: AppIcons.x,
                    tooltip: 'Закрыть',
                    color: palette.surface,
                    foreground: palette.text,
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (word.traditional != word.hanzi)
                      Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 6),
                        child: SelectableText(
                          'Традиционные: ${word.traditional}',
                          style: AppText.muted(context),
                        ),
                      ),
                    StudyWordPanel(word: word),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
