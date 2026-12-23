import 'package:material_ui/material_ui.dart';

import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../../domain/writing_exercise.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/neutral_note.dart';
import 'meaning_card.dart';
import 'writing_board.dart';

class WritingCard extends StatefulWidget {
  const WritingCard({
    super.key,
    required this.word,
    required this.exercise,
    required this.onCompleted,
  });

  final Word word;
  final WritingExercise exercise;
  final VoidCallback onCompleted;

  @override
  State<WritingCard> createState() {
    return _WritingCardState();
  }
}

class _WritingCardState extends State<WritingCard> {
  String _note = '';

  void _update(StrokeVerdict? verdict) {
    setState(() {
      _note = _noteFor(verdict);
    });
    if (verdict == null && widget.exercise.isComplete) {
      widget.onCompleted();
    }
  }

  String _noteFor(StrokeVerdict? verdict) {
    final exercise = widget.exercise;
    if (exercise.isComplete) {
      if (exercise.mistakes == 0) {
        return 'Готово, без ошибок';
      }
      return 'Готово, неточных черт: ${exercise.mistakes}';
    }
    switch (verdict) {
      case StrokeVerdict.reversed:
        return 'Эту черту ведут в другую сторону';
      case StrokeVerdict.rejected:
        return 'Не та черта, попробуй ещё раз';
      case StrokeVerdict.accepted:
      case null:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final exercise = widget.exercise;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (
                var index = 0;
                index < exercise.characters.length;
                index += 1
              )
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: WrittenCharacter(
                    character: exercise.characters[index],
                    written: index < exercise.characterIndex,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            widget.word.gloss,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppText.title(context),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: WritingBoard(exercise: exercise, onChanged: _update),
          ),
          SizedBox(
            height: 24,
            child: Text(
              _note,
              style: AppText.body(context).copyWith(color: palette.text),
            ),
          ),
          WordSound(
            word: widget.word,
            size: 26,
            label: _CurrentSyllable(
              word: widget.word,
              index: exercise.characterIndex,
              complete: exercise.isStageComplete,
            ),
          ),
          NeutralNote(word: widget.word),
        ],
      ),
    );
  }
}

class _CurrentSyllable extends StatelessWidget {
  const _CurrentSyllable({
    required this.word,
    required this.index,
    required this.complete,
  });

  final Word word;
  final int index;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final style = AppText.pinyin(context, size: 26);
    final colored = StudyScope.of(context).settings.colorsTones;
    final count = word.characters.length;
    final syllables = Syllable.split(word.pinyin, count: count);
    if (syllables.length != count) {
      return Text(word.pinyin, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          for (var position = 0; position < syllables.length; position += 1)
            TextSpan(
              text: syllables[position].text,
              style: style.copyWith(
                color: complete || position == index
                    ? palette.toneColor(
                        colored ? syllables[position].tone : null,
                      )
                    : palette.textMuted.withValues(alpha: 0.7),
              ),
            ),
        ],
      ),
    );
  }
}
