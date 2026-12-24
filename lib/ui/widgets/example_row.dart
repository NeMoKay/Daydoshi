import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/word_example.dart';
import '../theme/app_theme_data.dart';
import 'copy_button.dart';
import 'sound_button.dart';
import 'toned_pinyin.dart';

class ExampleRow extends StatelessWidget {
  const ExampleRow({super.key, required this.example});

  final WordExample example;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: SelectionArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    example.chinese,
                    style: AppText.hanzi(context, size: 22),
                  ),
                  TonedPinyin(pinyin: example.pinyin, size: 14),
                  Text(example.translation, style: AppText.muted(context)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          CopyButton(text: example.chinese, size: 34),
          SoundButton.inline(asset: SpeechAssets.example(example)),
        ],
      ),
    );
  }
}
