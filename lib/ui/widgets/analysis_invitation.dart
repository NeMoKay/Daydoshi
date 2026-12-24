import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'paper_cover.dart';
import 'sun_button.dart';

class AnalysisInvitation extends StatelessWidget {
  const AnalysisInvitation({
    super.key,
    required this.nothingFound,
    required this.onExample,
  });

  static const String example = '他晚上在家看电视。';
  static const List<(String, String, double)> _pieces = [
    ('他', 'кто', -0.045),
    ('晚上', 'когда', 0.03),
    ('在家', 'где', -0.02),
    ('看电视', 'что делает', 0.04),
  ];

  final bool nothingFound;
  final VoidCallback onExample;

  @override
  Widget build(BuildContext context) {
    final paper = Palette.of(context).paper(3);
    return PaperCover(
      paper: paper,
      sign: '句',
      radius: 34,
      signSize: 380,
      signPlace: const Alignment(1.3, 0.75),
      waveHeight: 170,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(36, 34, 36, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nothingFound
                    ? 'Здесь нет китайских предложений'
                    : 'Разложим фразу по словам',
                style: AppText.display(
                  context,
                  size: 30,
                ).copyWith(color: paper.onPocket),
              ),
              const SizedBox(height: 12),
              Text(
                nothingFound
                    ? 'Проверь, что в тексте есть иероглифы. А на примере '
                          'видно, как выглядит разбор.'
                    : 'Что значит каждое слово, почему оно стоит на своём '
                          'месте и какая тут грамматика, с примерами.',
                style: AppText.body(context)
                    .copyWith(fontSize: 17, color: paper.onPocket),
              ),
              const SizedBox(height: 30),
              Wrap(
                spacing: 12,
                runSpacing: 16,
                children: [
                  for (final (text, role, angle) in _pieces)
                    _Piece(text: text, role: role, angle: angle),
                ],
              ),
              const SizedBox(height: 32),
              SunButton(label: 'Разобрать пример', onPressed: onExample),
            ],
          ),
        ),
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece({required this.text, required this.role, required this.angle});

  final String text;
  final String role;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: PaperSheet(
        radius: 20,
        depth: PaperDepth.lifted,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: AppText.hanzi(context, size: 36).copyWith(height: 1.25),
            ),
            Text(role, style: AppText.muted(context)),
          ],
        ),
      ),
    );
  }
}
