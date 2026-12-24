import 'package:material_ui/material_ui.dart';

import '../../domain/basics.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/folding_card.dart';
import '../widgets/setting_rows.dart';
import '../widgets/stroke_demo.dart';
import '../widgets/sub_page.dart';
import '../widgets/tone_guide.dart';
import '../widgets/word_chip.dart';

class BasicsScreen extends StatefulWidget {
  const BasicsScreen({super.key});

  @override
  State<BasicsScreen> createState() {
    return _BasicsScreenState();
  }
}

class _BasicsScreenState extends State<BasicsScreen> {
  int? _opened = 0;

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Основы',
      note: '${basicsLessons.length} коротких уроков',
      children: [
        SettingBlock(
          children: [
            const SizedBox(height: 12),
            for (var index = 0; index < basicsLessons.length; index += 1)
              FoldingCard(
                number: index + 1,
                title: basicsLessons[index].title,
                subtitle: basicsLessons[index].subtitle,
                open: _opened == index,
                onPressed: () {
                  setState(() {
                    _opened = _opened == index ? null : index;
                  });
                },
                child: _LessonBody(lesson: basicsLessons[index]),
              ),
          ],
        ),
      ],
    );
  }
}

class _LessonBody extends StatelessWidget {
  const _LessonBody({required this.lesson});

  static const double _lineWidth = 720;

  final BasicsLesson lesson;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in lesson.blocks)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _block(context, block),
          ),
      ],
    );
  }

  Widget _block(BuildContext context, LessonBlock block) {
    final controller = StudyScope.of(context);
    switch (block) {
      case LessonText(:final title, :final text):
        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _lineWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title.isNotEmpty) ...[
                Text(title, style: AppText.title(context)),
                const SizedBox(height: 4),
              ],
              Text(text, style: AppText.body(context)),
            ],
          ),
        );
      case LessonWords(:final words):
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final hanzi in words)
              WordChip(word: controller.courseWord(hanzi)!),
          ],
        );
      case LessonStrokes(:final characters):
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final character in characters.split(''))
              StrokeDemo(character: controller.strokesFor(character)!),
          ],
        );
      case LessonTones():
        return const ToneRows();
    }
  }
}
