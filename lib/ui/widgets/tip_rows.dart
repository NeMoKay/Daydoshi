import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/paper_depth.dart';
import 'setting_rows.dart';

class TipRows extends StatelessWidget {
  const TipRows({super.key, required this.tips, this.nameWidth = 100});

  final Map<String, String> tips;
  final double nameWidth;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(context);
    return SettingBlock(
      depth: PaperDepth.flat,
      children: [
        for (final tip in tips.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: nameWidth,
                  child: Text(tip.key, style: style),
                ),
                Expanded(child: Text(tip.value, style: style)),
              ],
            ),
          ),
      ],
    );
  }
}
