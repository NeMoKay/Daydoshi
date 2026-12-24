import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'section_title.dart';

class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.children,
    this.note = '',
  });

  final String title;
  final String note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 22, 28, 10),
            child: Row(
              children: [
                RoundIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: 'Назад',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.display(context, size: 28),
                  ),
                ),
                const SizedBox(width: 12),
                Text(note, style: AppText.muted(context)),
              ],
            ),
          ),
          Expanded(child: PageBody(top: 8, children: children)),
        ],
      ),
    );
  }
}
