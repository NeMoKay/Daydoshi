import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/word_list.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/folder_card.dart';
import '../widgets/level_folders.dart';
import '../widgets/list_actions.dart';
import '../widgets/rounded_field.dart';
import '../widgets/section_title.dart';
import '../widgets/word_list_card.dart';
import 'basics_screen.dart';
import 'grammar_screen.dart';
import 'pinyin_screen.dart';
import 'word_list_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() {
    return _LibraryScreenState();
  }
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  List<WordList> _matching(StudyController controller, String query) {
    final needle = query.toLowerCase();
    final lists = [
      ...controller.ownLists,
      for (final level in StudyController.levels) ...[
        controller.levelList(level),
        ...controller.topicLists(level),
      ],
    ];
    return lists.where((list) {
      return list.title.toLowerCase().contains(needle);
    }).toList();
  }

  Future<void> _create() async {
    final list = await createOwnList(context);
    if (list != null && mounted) {
      await openWordList(context, list);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final query = _text.text.trim();
    return PageBody(
      children: [
        RoundedField(
          controller: _text,
          hint: 'Название списка: еда, учёба, время',
          onChanged: (value) {
            setState(() {});
          },
        ),
        if (query.isEmpty) ...[
          const SectionTitle('Коллекции'),
          const LevelFolders(),
          const SectionTitle('Справочник'),
          FolderGrid(folders: _reference(context)),
          const SectionTitle('Мои списки'),
          WordListGrid(
            first: AddListCard(label: 'Новый список', onPressed: _create),
            lists: controller.ownLists,
          ),
        ] else
          ..._results(context, _matching(controller, query)),
      ],
    );
  }

  void _open(Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return screen;
        },
      ),
    );
  }

  List<FolderCard> _reference(BuildContext context) {
    return [
      FolderCard(
        sheet: '一  二  三',
        title: 'Основы',
        description: 'тоны, звуки, черты, числа',
        onPressed: () {
          _open(const BasicsScreen());
        },
      ),
      FolderCard(
        sheet: '把  被  比',
        title: 'Грамматика',
        description: 'правила с примерами',
        onPressed: () {
          _open(const GrammarScreen());
        },
      ),
      FolderCard(
        sheet: 'bā  bá  bǎ  bà',
        title: 'Пиньинь',
        description: 'все слоги по тонам',
        onPressed: () {
          _open(const PinyinScreen());
        },
      ),
    ];
  }

  List<Widget> _results(BuildContext context, List<WordList> lists) {
    return [
      const SectionTitle('Найденные списки'),
      if (lists.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Text(
            'Списка с таким названием нет. '
            'Отдельное слово можно найти на вкладке «поиск».',
            textAlign: TextAlign.center,
            style: AppText.muted(context),
          ),
        )
      else
        WordListGrid(lists: lists, showsLevel: true),
    ];
  }
}
