import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/word_list.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/pressable.dart';
import '../widgets/rounded_field.dart';
import '../widgets/section_title.dart';
import '../widgets/word_list_card.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() {
    return _LibraryScreenState();
  }
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _text = TextEditingController();
  int? _level;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<WordList> _listsOf(StudyController controller, int level) {
    return [controller.levelList(level), ...controller.topicLists(level)];
  }

  List<WordList> _matching(StudyController controller, String query) {
    final needle = query.toLowerCase();
    return [
      for (final level in StudyController.levels)
        ..._listsOf(controller, level).where((list) {
          return list.title.toLowerCase().contains(needle);
        }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final level = _level ?? controller.settings.targetLevel;
    final query = _text.text.trim();
    final searching = query.isNotEmpty;
    final lists = searching
        ? _matching(controller, query)
        : _listsOf(controller, level);
    return PageBody(
      children: [
        RoundedField(
          controller: _text,
          hint: 'Название списка: еда, учёба, время',
          onChanged: (value) {
            setState(() {});
          },
        ),
        SectionTitle(
          searching ? 'Найденные списки' : 'Экзамен HSK 3.0',
          trailing: searching
              ? null
              : Row(
                  children: [
                    for (final option in StudyController.levels) ...[
                      const SizedBox(width: 8),
                      ChoicePill(
                        label: 'HSK $option',
                        selected: option == level,
                        onPressed: () {
                          setState(() {
                            _level = option;
                          });
                        },
                      ),
                    ],
                  ],
                ),
        ),
        if (lists.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'Списка с таким названием нет. '
              'Отдельное слово можно найти на вкладке «Поиск».',
              textAlign: TextAlign.center,
              style: AppText.muted(context),
            ),
          )
        else
          WordListGrid(lists: lists, showLevel: searching),
      ],
    );
  }
}
