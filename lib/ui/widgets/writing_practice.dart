import 'package:material_ui/material_ui.dart';

import '../../domain/strokes.dart';
import '../../domain/writing_exercise.dart';
import '../lesson/writing_board.dart';
import '../lesson/writing_card.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

Future<void> showWritingPractice(
  BuildContext context,
  List<CharacterStrokes> characters,
) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _WritingPractice(characters: characters);
    },
  );
}

class _WritingPractice extends StatefulWidget {
  const _WritingPractice({required this.characters});

  final List<CharacterStrokes> characters;

  @override
  State<_WritingPractice> createState() {
    return _WritingPracticeState();
  }
}

class _WritingPracticeState extends State<_WritingPractice> {
  static const double _width = 420;
  static const double _boardSize = 340;
  static const String _start = 'Обведи контур черта за чертой';

  WritingExercise? _exercise;
  String _note = _start;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _exercise ??= StudyScope.of(context).practiceFor(widget.characters);
  }

  void _update(StrokeVerdict? verdict) {
    setState(() {
      _note = WritingCard.noteFor(_exercise!, verdict);
    });
  }

  void _restart() {
    setState(() {
      _exercise = StudyScope.of(context).practiceFor(widget.characters);
      _note = _start;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final exercise = _exercise!;
    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _width),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Напиши: '
                      '${[for (final one in widget.characters) one.character].join()}',
                      style: AppText.title(context).copyWith(fontSize: 20),
                    ),
                  ),
                  RoundIconButton(
                    icon: AppIcons.x,
                    tooltip: 'Закрыть письмо',
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SizedBox(
                  height: _boardSize,
                  child: WritingBoard(exercise: exercise, onChanged: _update),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _note,
                textAlign: TextAlign.center,
                style: AppText.body(context),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PillButton(
                    label: 'Подсказка',
                    icon: AppIcons.lightbulb,
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    compact: true,
                    onPressed: exercise.isComplete
                        ? null
                        : () {
                            setState(exercise.showHint);
                          },
                  ),
                  const SizedBox(width: 10),
                  PillButton(
                    label: 'Заново',
                    icon: AppIcons.arrowCounterClockwise,
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    compact: true,
                    onPressed: _restart,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
