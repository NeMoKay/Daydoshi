import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../domain/study_session.dart';
import '../scene/lesson_sea.dart';
import '../speaking/voice_check.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme_data.dart';
import '../theme/duo_icon.dart';
import '../theme/palette.dart';
import '../theme/paper_depth.dart';
import '../widgets/pressable.dart';

class LessonHeader extends StatelessWidget {
  const LessonHeader({super.key, required this.title, required this.session});

  final String title;
  final StudySession session;

  @override
  Widget build(BuildContext context) {
    final position = min(session.finished + 1, session.total);
    return LessonBar(
      title: title,
      position: position,
      total: session.total,
      passed: session.finished,
      combo: session.combo,
    );
  }
}

class LessonBar extends StatelessWidget {
  const LessonBar({
    super.key,
    required this.title,
    required this.position,
    required this.total,
    required this.passed,
    this.combo = 0,
  });

  static const double _sides = 96;

  final String title;
  final int position;
  final int total;
  final int passed;
  final int combo;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: _sides,
              child: Align(
                alignment: Alignment.centerLeft,
                child: RoundIconButton(
                  icon: AppIcons.arrowLeft,
                  tooltip: 'Закончить урок',
                  color: palette.surface,
                  foreground: palette.text,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.display(context, size: 21),
              ),
            ),
            SizedBox(
              width: _sides,
              child: Align(
                alignment: Alignment.centerRight,
                child: PaperSheet(
                  color: palette.card,
                  radius: 18,
                  depth: PaperDepth.low,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  child: Text(
                    '$position/$total',
                    style: AppText.body(context)
                        .copyWith(fontWeight: FontWeight.w700, height: 1.2),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Stack(
          clipBehavior: Clip.none,
          children: [
            VoyageLine(share: total == 0 ? 1 : passed / total),
            Positioned(right: 118, top: 9, child: _ComboMark(combo: combo)),
          ],
        ),
      ],
    );
  }
}

class _ComboMark extends StatelessWidget {
  const _ComboMark({required this.combo});

  static const int _shownFrom = 3;

  final int combo;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return AnimatedSwitcher(
      duration: AppMotion.change,
      switchInCurve: AppMotion.arrive,
      transitionBuilder: (child, motion) {
        return FadeTransition(
          opacity: motion,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1).animate(motion),
            child: child,
          ),
        );
      },
      child: combo < _shownFrom
          ? const SizedBox()
          : Container(
              key: ValueKey(combo),
              padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
              decoration: BoxDecoration(
                color: palette.highlight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  DuoIcon(
                    DuoIcons.flame,
                    size: 17,
                    color: palette.onHighlight,
                    fill: palette.seal.withValues(alpha: 0.75),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$combo подряд',
                    style: AppText.muted(context).copyWith(
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      color: palette.onHighlight,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class LessonDeck extends StatelessWidget {
  const LessonDeck({super.key, required this.waiting, required this.child});

  static const int _shown = 2;
  static const double _step = 11;

  final int waiting;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final under = waiting.clamp(0, _shown);
    final behind = palette.isDaydoshi
        ? const Color(0xFF4A2430)
        : const Color(0xFFE3F5EE);
    return Stack(
      children: [
        for (var index = under; index > 0; index -= 1)
          Positioned(
            left: index * 17,
            right: index * 17,
            top: 60,
            bottom: (_shown - index) * _step,
            child: PaperSheet(
              color: Color.lerp(palette.card, behind, index / _shown),
              radius: 34,
              depth: PaperDepth.low,
              child: const SizedBox.expand(),
            ),
          ),
        Positioned.fill(bottom: _shown * _step, child: child),
      ],
    );
  }
}

class FlyingCard extends StatelessWidget {
  const FlyingCard({
    super.key,
    required this.flight,
    required this.verdict,
    required this.step,
    required this.child,
  });

  final Animation<double> flight;
  final bool? verdict;
  final int step;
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
            child: RisingCard(
              step: step,
              child: PaperSheet(
                color: leaving ? color : palette.card,
                radius: 36,
                depth: PaperDepth.lifted,
                clips: true,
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
          ),
        );
      },
    );
  }
}

class RisingCard extends StatelessWidget {
  const RisingCard({super.key, required this.step, required this.child});

  final int step;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(step),
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.change,
      curve: AppMotion.arrive,
      child: child,
      builder: (context, value, card) {
        return Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: Transform.scale(scale: 0.965 + 0.035 * value, child: card),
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
    this.voice,
    this.speaks = false,
    this.onVoice,
  });

  static const double _wideSide = 98;
  static const double _narrowSide = 74;

  final bool? verdict;
  final bool? suggestion;
  final bool showsExamples;
  final VoidCallback onSkip;
  final void Function(bool passed) onAnswer;
  final VoidCallback? onExamples;
  final VoidCallback onHint;
  final VoiceCheck? voice;
  final bool speaks;
  final VoidCallback? onVoice;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final busy = verdict != null;
    final voice = this.voice;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _Fading(
          visible: !busy && !showsExamples,
          child: RoundIconButton(
            icon: AppIcons.trash,
            tooltip: 'Не учить это слово',
            color: palette.surface,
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
        Row(
          children: [
            _Fading(
              visible: !busy && onExamples != null,
              child: _SideButton(
                icon: AppIcons.bookOpen,
                label: 'Примеры',
                tooltip: showsExamples
                    ? 'Вернуться к слову (E)'
                    : 'Примеры (E)',
                width: voice == null ? _wideSide : _narrowSide,
                color: showsExamples ? palette.strong : palette.surface,
                foreground: showsExamples ? palette.onStrong : palette.text,
                onPressed: onExamples,
              ),
            ),
            if (voice != null) ...[
              const SizedBox(width: 8),
              _Fading(
                visible: !busy && !showsExamples && onVoice != null,
                child: _VoiceSideButton(
                  voice: voice,
                  opened: speaks,
                  width: _narrowSide,
                  onPressed: onVoice,
                ),
              ),
            ],
          ],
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
            color: palette.surface,
            foreground: palette.text,
            size: 48,
            onPressed: onHint,
          ),
        ),
      ],
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.width,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final double width;
  final Color color;
  final Color foreground;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Pressable(
        semanticLabel: label,
        color: color,
        radius: 24,
        depth: PaperDepth.low,
        onPressed: onPressed,
        child: SizedBox(
          width: width,
          height: 48,
          child: Icon(icon, size: 24, color: foreground),
        ),
      ),
    );
  }
}

class _VoiceSideButton extends StatelessWidget {
  const _VoiceSideButton({
    required this.voice,
    required this.opened,
    required this.width,
    required this.onPressed,
  });

  final VoiceCheck voice;
  final bool opened;
  final double width;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ListenableBuilder(
      listenable: voice,
      builder: (context, child) {
        if (voice.phase == VoicePhase.listening) {
          return _button(
            icon: AppIcons.stopFill,
            tooltip: 'Закончить запись (V)',
            color: palette.accent,
            foreground: palette.onAccent,
          );
        }
        return _button(
          icon: AppIcons.microphone,
          tooltip: opened ? 'Вернуться к слову (V)' : 'Сказать вслух (V)',
          color: opened ? palette.strong : palette.surface,
          foreground: opened ? palette.onStrong : palette.text,
        );
      },
    );
  }

  Widget _button({
    required IconData icon,
    required String tooltip,
    required Color color,
    required Color foreground,
  }) {
    return _SideButton(
      icon: icon,
      label: 'Сказать вслух',
      tooltip: tooltip,
      width: width,
      color: color,
      foreground: foreground,
      onPressed: onPressed,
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
    final palette = Palette.of(context);
    return AnimatedContainer(
      duration: AppMotion.hover,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: suggested ? palette.text : palette.surface,
        boxShadow: PaperShadow.of(palette, PaperDepth.card),
      ),
      child: RoundIconButton(
        icon: icon,
        tooltip: tooltip,
        color: color,
        foreground: foreground,
        size: 74,
        depth: PaperDepth.flat,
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
