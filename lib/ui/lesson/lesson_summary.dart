import 'package:material_ui/material_ui.dart';

import '../../domain/learning_plan.dart';
import '../../domain/study_session.dart';
import '../../domain/word.dart';
import '../plural.dart';
import '../practice/new_seals.dart';
import '../practice/practice_summary.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import '../widgets/word_list_card.dart';
import '../widgets/word_wrap.dart';

class LessonSummary extends StatelessWidget {
  const LessonSummary({
    super.key,
    required this.session,
    required this.onContinue,
  });

  static const int _shownWords = 24;

  final StudySession session;
  final void Function(LearningPlan plan) onContinue;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final controller = StudyScope.of(context);
    final hard = session.hardWords.take(_shownWords).toList();
    final easy = session.easyWords.take(_shownWords - hard.length).toList();
    final today = controller.todayPlan();
    final next = today.isEmpty ? controller.extraPlan() : today;
    final goal = controller.settings.dailyGoal;
    final learned = controller.learnedToday;
    return SummaryScene(
      seal: '完成',
      words: [...hard, ...easy],
      actions: [
        PillButton(
          label: 'Готово',
          color: palette.accent,
          foreground: palette.onAccent,
          autofocus: true,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        if (!next.isEmpty)
          PillButton(
            label: 'Учить ещё',
            color: palette.surfaceMuted,
            foreground: palette.text,
            onPressed: () {
              onContinue(next);
            },
          ),
      ],
      children: [
        Text('Урок пройден', style: AppText.display(context, size: 38)),
        const SizedBox(height: 14),
        Text(
          'Пройдено: ${wordsCount(session.finishedWords)}. '
          'С ошибками: ${session.mistakes}.',
          style: AppText.title(context),
        ),
        if (session.bestCombo > 2)
          Text(
            'Лучшая серия без ошибок: ${session.bestCombo}.',
            style: AppText.title(context),
          ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text('Новых за сегодня', style: AppText.body(context)),
            ),
            Text('$learned из $goal', style: AppText.body(context)),
          ],
        ),
        const SizedBox(height: 7),
        PaperBar(
          value: learned / goal,
          color: palette.isDaydoshi ? palette.accent : palette.right,
          thickness: 10,
        ),
        const NewSeals(),
        if (hard.isNotEmpty)
          _Words(title: 'Стоит повторить', words: hard, marked: true),
        if (easy.isNotEmpty)
          _Words(title: 'Получилось', words: easy, marked: false),
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({
    required this.title,
    required this.words,
    required this.marked,
  });

  final String title;
  final List<Word> words;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.heading(context, size: 17)),
          const SizedBox(height: 10),
          WordWrap(words: words, marked: marked),
        ],
      ),
    );
  }
}
