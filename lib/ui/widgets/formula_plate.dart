import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class FormulaPlate extends StatelessWidget {
  const FormulaPlate({super.key, required this.formula});

  final String formula;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Palette.of(context).surfaceMuted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(formula, style: AppText.body(context)),
      ),
    );
  }
}
