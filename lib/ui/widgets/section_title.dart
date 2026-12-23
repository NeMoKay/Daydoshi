import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 30, bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text, style: AppText.display(context, size: 22)),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class SectionLink extends StatelessWidget {
  const SectionLink({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Pressable(
      onPressed: onPressed,
      color: palette.background,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Text(label, style: AppText.muted(context)),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.top = 28});

  static const double maximumWidth = 1080;

  final List<Widget> children;
  final double top;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maximumWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(28, top, 28, 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
