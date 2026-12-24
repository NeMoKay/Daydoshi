import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'paper_cover.dart';
import 'pressable.dart';
import 'section_title.dart';

class SubPage extends StatelessWidget {
  const SubPage({
    super.key,
    required this.title,
    required this.sign,
    required this.paper,
    required this.children,
    this.note = '',
  });

  final String title;
  final String sign;
  final int paper;
  final String note;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final paper = palette.paper(this.paper);
    return Scaffold(
      body: Column(
        children: [
          WavyCover(
            paper: paper,
            sign: sign,
            signSize: 260,
            signPlace: const Alignment(0.8, 0.1),
            edge: palette.background,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.display(
                            context,
                            size: 32,
                          ).copyWith(color: paper.onPocket),
                        ),
                        Text(
                          note,
                          style: AppText.body(context)
                              .copyWith(color: paper.onPocket),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: PageBody(top: 14, children: children)),
        ],
      ),
    );
  }
}
