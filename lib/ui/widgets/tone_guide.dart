import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import 'dialogs.dart';
import 'setting_rows.dart';
import 'sound_button.dart';
import 'tone_shape.dart';
import 'toned_pinyin.dart';

class ToneLesson {
  const ToneLesson({
    required this.tone,
    required this.title,
    required this.description,
    required this.sample,
  });

  static const List<ToneLesson> all = [
    ToneLesson(
      tone: 1,
      title: 'Первый: ровный',
      description: 'Высоко и ровно, будто тянешь одну ноту.',
      sample: '三',
    ),
    ToneLesson(
      tone: 2,
      title: 'Второй: вверх',
      description: 'Голос поднимается, как в вопросе «Что?»',
      sample: '人',
    ),
    ToneLesson(
      tone: 3,
      title: 'Третий: вниз и вверх',
      description:
          'Голос опускается низко, потом немного поднимается. '
          'Перед другим слогом остаётся внизу.',
      sample: '我',
    ),
    ToneLesson(
      tone: 4,
      title: 'Четвёртый: вниз',
      description: 'Резко падает, как в приказе «Стой!»',
      sample: '是',
    ),
    ToneLesson(
      tone: Syllable.neutralTone,
      title: 'Нейтральный',
      description: 'Коротко и тихо, без своего движения.',
      sample: '吗',
    ),
  ];

  final int tone;
  final String title;
  final String description;
  final String sample;
}

Future<void> showToneGuide(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return SoftDialog(
        title: 'Тоны',
        width: 540,
        children: [
          const SettingBlock(depth: PaperDepth.flat, children: [ToneRows()]),
          DialogButton(
            label: 'Понятно',
            primary: true,
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}

class ToneRows extends StatelessWidget {
  const ToneRows({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final lesson in ToneLesson.all) _ToneRow(lesson: lesson)],
    );
  }
}

class _ToneRow extends StatelessWidget {
  const _ToneRow({required this.lesson});

  final ToneLesson lesson;

  Word? _sample(BuildContext context) {
    for (final word in StudyScope.of(context).levelList(1).words) {
      if (word.hanzi == lesson.sample) {
        return word;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final sample = _sample(context);
    final asset = sample == null ? null : SpeechAssets.word(sample);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          ToneShape(
            tone: lesson.tone,
            color: palette.toneColor(lesson.tone),
            size: const Size(46, 32),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson.title, style: AppText.body(context)),
                Text(lesson.description, style: AppText.muted(context)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (sample != null && asset != null)
            SizedBox(
              width: 112,
              child: Align(
                alignment: Alignment.centerRight,
                child: SoundButton.inline(
                  asset: asset,
                  size: 16,
                  label: Row(
                    children: [
                      Text(
                        sample.hanzi,
                        style: AppText.hanzi(context, size: 24),
                      ),
                      const SizedBox(width: 6),
                      TonedPinyin(pinyin: sample.pinyin, size: 16),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
