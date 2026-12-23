import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/word_list.dart';
import '../screens/collection_screen.dart';
import '../study_scope.dart';
import 'folder_card.dart';

class LevelFolders extends StatelessWidget {
  const LevelFolders({super.key});

  String _describe(StudyController controller, List<WordList> lists) {
    final finished = lists.where((list) {
      return controller.masteredIn(list) == list.words.length;
    });
    return '${finished.length} списков из ${lists.length}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    return FolderGrid(
      folders: [
        for (final level in StudyController.levels)
          FolderCard(
            sheet: controller
                .levelList(level)
                .words
                .take(4)
                .map((word) => word.hanzi)
                .join('  '),
            title: 'HSK $level',
            description: _describe(controller, controller.topicLists(level)),
            onPressed: () {
              openCollection(context, level);
            },
          ),
      ],
    );
  }
}
