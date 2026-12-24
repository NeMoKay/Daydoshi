import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../lesson/lesson_frame.dart';
import '../scene/lesson_sea.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';

class TrainerFrame extends StatelessWidget {
  const TrainerFrame({
    super.key,
    required this.title,
    required this.position,
    required this.total,
    required this.passed,
    required this.step,
    required this.card,
    required this.controls,
    required this.onKey,
    this.combo = 0,
    this.note,
    this.width = 760,
  });

  final String title;
  final int position;
  final int total;
  final int passed;
  final int combo;
  final int step;
  final Widget card;
  final Widget controls;
  final Widget? note;
  final double width;
  final bool Function(LogicalKeyboardKey key) onKey;

  KeyEventResult _handle(BuildContext context, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    return onKey(event.logicalKey)
        ? KeyEventResult.handled
        : KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        return _handle(context, event);
      },
      child: LessonSea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                children: [
                  LessonBar(
                    title: title,
                    position: position,
                    total: total,
                    passed: passed,
                    combo: combo,
                  ),
                  ?note,
                  const SizedBox(height: 12),
                  Expanded(
                    child: LessonDeck(
                      waiting: total - position,
                      child: RisingCard(
                        step: step,
                        child: PaperSheet(
                          color: Palette.of(context).card,
                          radius: 36,
                          depth: PaperDepth.lifted,
                          clips: true,
                          child: card,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(height: 76, child: Center(child: controls)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VerdictStrip extends StatelessWidget {
  const VerdictStrip({super.key, required this.verdict, required this.child});

  final bool? verdict;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final verdict = this.verdict;
    final color = verdict == null
        ? palette.card
        : verdict
        ? palette.right
        : palette.wrong;
    return AnimatedContainer(
      duration: AppMotion.change,
      curve: AppMotion.arrive,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(26, 16, 26, 18),
      color: color,
      child: DefaultTextStyle.merge(
        style: AppText.body(context).copyWith(
          color: verdict == null
              ? palette.text
              : verdict
              ? palette.onRight
              : palette.onWrong,
        ),
        child: child,
      ),
    );
  }
}
