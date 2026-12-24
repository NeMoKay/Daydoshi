import 'package:material_ui/material_ui.dart';

import '../../app/sign_studio.dart';
import '../../domain/sign_breakdown.dart';
import '../plural.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';
import 'toned_pinyin.dart';
import 'word_details.dart';

Future<void> showPartDialog(BuildContext context, SignPart part) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _PartDialog(part: part);
    },
  );
}

class _PartDialog extends StatelessWidget {
  const _PartDialog({required this.part});

  static const double _width = 640;
  static const double _tileWidth = 190;
  static const double _tileHeight = 74;
  static const double _gap = 10;

  final SignPart part;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final samples = StudyScope.of(context).signs.signsWith(part.sign);
    return Dialog(
      backgroundColor: palette.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _width, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 24, 26, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PartHeader(part: part, count: samples.length),
              const SizedBox(height: 18),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 26),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _tileWidth + _gap,
                    mainAxisExtent: _tileHeight,
                    crossAxisSpacing: _gap,
                    mainAxisSpacing: _gap,
                  ),
                  itemCount: samples.length,
                  itemBuilder: (context, index) {
                    return _SampleTile(sample: samples[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartHeader extends StatelessWidget {
  const _PartHeader({required this.part, required this.count});

  final SignPart part;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Row(
      children: [
        Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Text(
            part.sign,
            style: AppText.hanzi(context, size: 50).copyWith(height: 1.1),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (part.name.isNotEmpty)
                Text(part.name, style: AppText.display(context, size: 24)),
              const SizedBox(height: 4),
              Text(
                'Есть в ${plural(count, 'иероглифе', 'иероглифах', 'иероглифах')} '
                'из твоих слов',
                style: AppText.muted(context),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        RoundIconButton(
          icon: AppIcons.x,
          tooltip: 'Закрыть',
          color: palette.surfaceMuted,
          foreground: palette.text,
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}

class _SampleTile extends StatelessWidget {
  const _SampleTile({required this.sample});

  final SignSample sample;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final word = sample.word;
    final note = word.hanzi == sample.sign
        ? word.gloss
        : '${word.hanzi} ${word.gloss}';
    return Pressable(
      semanticLabel: '${sample.sign}, ${sample.reading}, $note',
      color: palette.surfaceMuted,
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onPressed: () {
        showWordDialog(context, word);
      },
      child: ExcludeSemantics(
        child: Row(
          children: [
            Text(
              sample.sign,
              style: AppText.hanzi(context, size: 36).copyWith(height: 1.1),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TonedPinyin(pinyin: sample.reading, size: 16, count: 1),
                  Text(
                    note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.muted(context).copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
