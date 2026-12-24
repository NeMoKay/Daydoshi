import 'package:material_ui/material_ui.dart';

import '../../app/study_controller.dart';
import '../../domain/word_collection.dart';
import '../screens/collection_screen.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/palette.dart';
import 'collection_look.dart';
import 'folder_card.dart';

class LevelFolders extends StatelessWidget {
  const LevelFolders({super.key});

  static const List<String> _sheets = [
    '你好  家  茶',
    '大海  花  笑',
    '月亮  船  风',
    '梦想  森林  云',
    '龙  命运  勇气',
  ];

  String _describe(LevelProgress progress) {
    return '${progress.mastered} из ${progress.total}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    final palette = Palette.of(context);
    return FolderGrid(
      widestFolder: 215,
      folders: [
        for (final level in StudyController.levels)
          FolderCard(
            sheet: _sheets[level - 1],
            title: 'HSK $level',
            description: _describe(controller.levelProgress(level)),
            colors: palette.paper(level - 1),
            share: controller.levelProgress(level).share,
            onPressed: () {
              openLevel(context, level);
            },
          ),
      ],
    );
  }
}

class ThemeFolders extends StatelessWidget {
  const ThemeFolders({super.key});

  FolderCard _folder(BuildContext context, WordCollection collection) {
    final look = CollectionLook.of(collection);
    return FolderCard(
      sheet: look.sheet,
      title: collection.title,
      description: wordsCount(collection.everything.words.length),
      colors: look.colors,
      emblem: EmblemPainter(look.folder),
      textPadding: look.textPadding,
      onPressed: () {
        openCollection(context, collection);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudyScope.of(context);
    return FolderGrid(
      widestFolder: 360,
      folders: [
        for (final collection in controller.collections)
          _folder(context, collection),
      ],
    );
  }
}
