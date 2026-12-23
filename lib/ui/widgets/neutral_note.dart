import 'package:material_ui/material_ui.dart';

import '../../domain/syllable.dart';
import '../../domain/word.dart';
import '../theme/app_theme_data.dart';

String? neutralNote(Word word) {
  final syllables = Syllable.split(word.pinyin, count: word.characters.length);
  final neutral = syllables.where((syllable) {
    return syllable.tone == Syllable.neutralTone;
  }).toList();
  if (neutral.isEmpty) {
    return null;
  }
  if (neutral.length == syllables.length) {
    return 'нейтральный тон';
  }
  final names = neutral.map((syllable) {
    return syllable.text;
  }).toSet();
  return '${names.join(', ')} — нейтральный тон';
}

class NeutralNote extends StatelessWidget {
  const NeutralNote({super.key, required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final note = neutralNote(word);
    if (note == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(note, style: AppText.muted(context)),
    );
  }
}
