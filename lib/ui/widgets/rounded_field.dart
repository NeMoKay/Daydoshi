import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';

class RoundedField extends StatefulWidget {
  const RoundedField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<RoundedField> createState() {
    return _RoundedFieldState();
  }
}

class _RoundedFieldState extends State<RoundedField> {
  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(color: palette.surface, width: 2),
    );
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, child) {
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: PaperShadow.of(palette, PaperDepth.low),
          ),
          child: TextField(
            controller: widget.controller,
            autofocus: widget.autofocus,
            onChanged: widget.onChanged,
            style: AppText.body(context).copyWith(fontSize: 17),
            cursorColor: palette.accent,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: AppText.muted(context).copyWith(fontSize: 16),
              filled: true,
              fillColor: palette.surface,
              hoverColor: palette.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 18, right: 10),
                child: Icon(AppIcons.magnifyingGlass, color: palette.textMuted),
              ),
              suffixIcon: widget.controller.text.isEmpty
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconButton(
                        onPressed: _clear,
                        tooltip: 'Очистить',
                        icon: Icon(AppIcons.x, color: palette.textMuted),
                      ),
                    ),
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: BorderSide(color: palette.accent, width: 2),
              ),
            ),
          ),
        );
      },
    );
  }
}
