import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';

class FoldingCard extends StatelessWidget {
  const FoldingCard({
    super.key,
    required this.title,
    required this.open,
    required this.onPressed,
    required this.child,
    this.subtitle,
    this.number,
  });

  static const Duration _duration = Duration(milliseconds: 180);

  final String title;
  final String? subtitle;
  final int? number;
  final bool open;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final note = subtitle;
    final mark = number;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: open ? palette.highlight : palette.cardMark,
              width: 1.4,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                expanded: open,
                child: InkWell(
                  onTap: onPressed,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Row(
                      children: [
                        if (mark != null) ...[
                          _Number(value: mark, strong: open),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: AppText.body(context)
                                    .copyWith(fontWeight: FontWeight.w700),
                              ),
                              if (note != null)
                                Text(note, style: AppText.muted(context)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        AnimatedRotation(
                          turns: open ? 0.5 : 0,
                          duration: _duration,
                          child: Icon(
                            AppIcons.caretDown,
                            size: 18,
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: _duration,
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: open
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                        child: child,
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number({required this.value, required this.strong});

  final int value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: strong ? palette.highlight : palette.surfaceMuted,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$value',
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: strong ? palette.onHighlight : palette.text,
        ),
      ),
    );
  }
}
