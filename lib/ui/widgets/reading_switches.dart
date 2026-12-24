import 'package:material_ui/material_ui.dart';

import 'pressable.dart';

enum ReadingLayer {
  pinyin('Пиньинь'),
  translation('Перевод'),
  spaces('Пробелы');

  const ReadingLayer(this.title);

  final String title;
}

class ReadingSwitches extends StatelessWidget {
  const ReadingSwitches({
    super.key,
    required this.layers,
    required this.onToggled,
  });

  final Set<ReadingLayer> layers;
  final ValueChanged<ReadingLayer> onToggled;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final layer in ReadingLayer.values)
          ChoicePill(
            label: layer.title,
            selected: layers.contains(layer),
            onPressed: () {
              onToggled(layer);
            },
          ),
      ],
    );
  }
}
