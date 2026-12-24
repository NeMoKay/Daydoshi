import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/paper_depth.dart';

class ProgressPanel extends StatelessWidget {
  const ProgressPanel({
    super.key,
    required this.child,
    this.title,
    this.note,
    this.action,
    this.padding = const EdgeInsets.fromLTRB(28, 26, 28, 26),
  });

  final String? title;
  final String? note;
  final Widget? action;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final note = this.note;
    return PaperSheet(
      radius: 34,
      padding: padding,
      child: title == null
          ? child
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: AppText.heading(context, size: 20),
                        ),
                      ),
                    ),
                    ?action,
                  ],
                ),
                if (note != null) ...[
                  const SizedBox(height: 3),
                  Text(note, style: AppText.muted(context)),
                ],
                const SizedBox(height: 18),
                child,
              ],
            ),
    );
  }
}
