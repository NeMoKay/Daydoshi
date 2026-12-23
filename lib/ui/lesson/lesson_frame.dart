import 'package:material_ui/material_ui.dart';

import '../../domain/study_session.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';

class LessonHeader extends StatelessWidget {
  const LessonHeader({super.key, required this.title, required this.session});

  final String title;
  final StudySession session;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final position = session.finished < session.total
        ? session.finished + 1
        : session.total;
    return Column(
      children: [
        Row(
          children: [
            RoundIconButton(
              icon: AppIcons.arrowLeft,
              tooltip: 'Закончить урок',
              color: palette.cardButton,
              foreground: palette.text,
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.title(context).copyWith(fontSize: 19),
              ),
            ),
            const SizedBox(width: 44),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$position/${session.total}',
                style: AppText.muted(context).copyWith(color: palette.text),
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    end: session.total == 0
                        ? 1
                        : session.finished / session.total,
                  ),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, value, child) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 5,
                      color: palette.strong,
                      backgroundColor: palette.text.withValues(alpha: 0.16),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class FlyingCard extends StatelessWidget {
  const FlyingCard({
    super.key,
    required this.flight,
    required this.verdict,
    required this.child,
  });

  final Animation<double> flight;
  final bool? verdict;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final passed = verdict;
    return AnimatedBuilder(
      animation: flight,
      child: child,
      builder: (context, card) {
        final leaving = passed != null;
        final progress = leaving ? Curves.easeIn.transform(flight.value) : 0.0;
        final side = passed == true ? 1.0 : -1.0;
        final tint = passed == true ? palette.right : palette.wrong;
        final color = Color.lerp(palette.card, tint, progress.clamp(0, 1))!;
        final width = MediaQuery.sizeOf(context).width;
        return Transform.translate(
          offset: Offset(side * width * 0.75 * progress, 0),
          child: Transform.rotate(
            angle: side * 0.24 * progress,
            child: Container(
              decoration: BoxDecoration(
                color: leaving ? color : palette.card,
                borderRadius: BorderRadius.circular(36),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(opacity: 1 - 0.8 * progress, child: card),
                  if (passed != null)
                    Align(
                      alignment: Alignment(-side * 0.86, -0.9),
                      child: Opacity(
                        opacity: (progress * 3).clamp(0, 1),
                        child: _VerdictMark(passed: passed),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VerdictMark extends StatelessWidget {
  const _VerdictMark({required this.passed});

  final bool passed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = passed ? palette.onRight : palette.onWrong;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed ? AppIcons.smileyFill : AppIcons.smileySadFill,
          size: 62,
          color: color,
        ),
        Text(
          passed ? 'знаю' : 'не знаю',
          style: AppText.title(context).copyWith(color: color),
        ),
      ],
    );
  }
}

class LessonActions extends StatelessWidget {
  const LessonActions({
    super.key,
    required this.verdict,
    required this.suggestion,
    required this.showsExamples,
    required this.onSkip,
    required this.onAnswer,
    required this.onExamples,
    required this.onHint,
  });

  final bool? verdict;
  final bool? suggestion;
  final bool showsExamples;
  final VoidCallback onSkip;
  final void Function(bool passed) onAnswer;
  final VoidCallback? onExamples;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final busy = verdict != null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _Fading(
          visible: !busy && !showsExamples,
          child: RoundIconButton(
            icon: AppIcons.trash,
            tooltip: 'Не учить это слово',
            color: palette.cardButton,
            foreground: palette.text,
            size: 48,
            onPressed: onSkip,
          ),
        ),
        _Fading(
          visible: verdict != true && !showsExamples,
          child: _AnswerButton(
            icon: AppIcons.x,
            tooltip: 'Не знаю (1 или ←)',
            color: palette.wrong,
            foreground: palette.onWrong,
            suggested: suggestion == false,
            onPressed: () {
              onAnswer(false);
            },
          ),
        ),
        _Fading(
          visible: !busy && onExamples != null,
          child: Tooltip(
            message: showsExamples ? 'Вернуться к слову (E)' : 'Примеры (E)',
            excludeFromSemantics: true,
            child: Pressable(
              semanticLabel: 'Примеры',
              color: showsExamples ? palette.strong : palette.cardButton,
              radius: 24,
              onPressed: onExamples,
              child: SizedBox(
                width: 98,
                height: 48,
                child: Icon(
                  AppIcons.bookOpen,
                  size: 24,
                  color: showsExamples ? palette.onStrong : palette.text,
                ),
              ),
            ),
          ),
        ),
        _Fading(
          visible: verdict != false && !showsExamples,
          child: _AnswerButton(
            icon: AppIcons.check,
            tooltip: 'Знаю (2 или →)',
            color: palette.right,
            foreground: palette.onRight,
            suggested: suggestion == true,
            onPressed: () {
              onAnswer(true);
            },
          ),
        ),
        _Fading(
          visible: !busy,
          child: RoundIconButton(
            icon: AppIcons.lightbulb,
            tooltip: 'Подсказка (H)',
            color: palette.cardButton,
            foreground: palette.text,
            size: 48,
            onPressed: onHint,
          ),
        ),
      ],
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.foreground,
    required this.suggested,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final Color foreground;
  final bool suggested;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: 3,
          color: suggested ? foreground : foreground.withValues(alpha: 0),
        ),
      ),
      child: RoundIconButton(
        icon: icon,
        tooltip: tooltip,
        color: color,
        foreground: foreground,
        size: 74,
        onPressed: onPressed,
      ),
    );
  }
}

class _Fading extends StatelessWidget {
  const _Fading({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0.35,
        duration: const Duration(milliseconds: 160),
        child: child,
      ),
    );
  }
}
