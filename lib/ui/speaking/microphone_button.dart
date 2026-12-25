import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../services_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import 'voice_check.dart';
import 'voice_wave.dart';

class MicrophoneButton extends StatelessWidget {
  const MicrophoneButton({
    super.key,
    required this.check,
    required this.tooltip,
    required this.sampleAsset,
    required this.sampleLabel,
    required this.onPressed,
    this.compact = false,
  });

  static const double _size = 72;
  static const double _compactSize = 60;
  static const double _waveHeight = 96;
  static const double _compactWaveHeight = 74;
  static const double _sideWidth = 220;

  final VoiceCheck check;
  final String tooltip;
  final String? sampleAsset;
  final String sampleLabel;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final listening = check.phase == VoicePhase.listening;
    final button = RoundIconButton(
      icon: listening ? AppIcons.stopFill : AppIcons.microphone,
      tooltip: listening ? 'Закончить запись' : tooltip,
      color: listening ? palette.accent : palette.strong,
      foreground: listening ? palette.onAccent : palette.onStrong,
      size: compact ? _compactSize : _size,
      onPressed: check.phase == VoicePhase.thinking ? null : onPressed,
    );
    if (check.report != null) {
      return _besideRecordings(palette, button);
    }
    return Column(
      children: [
        VoiceWave(
          loudness: check.coach.loudness,
          active: listening,
          height: compact ? _compactWaveHeight : _waveHeight,
          child: button,
        ),
        SizedBox(height: compact ? 4 : 8),
        Text(
          check.message,
          textAlign: TextAlign.center,
          style: AppText.muted(context),
        ),
        SizedBox(height: compact ? 8 : 14),
      ],
    );
  }

  Widget _besideRecordings(Palette palette, Widget button) {
    final sample = sampleAsset;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, compact ? 2 : 6, 12, compact ? 12 : 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _Side(
            width: _sideWidth,
            alignment: Alignment.centerRight,
            child: _PlayButton(
              label: 'Моя запись',
              color: palette.surfaceMuted,
              foreground: palette.text,
              onPressed: (speaker) {
                speaker.playFile(check.attempt!.recording);
              },
            ),
          ),
          const SizedBox(width: 18),
          button,
          const SizedBox(width: 18),
          _Side(
            width: _sideWidth,
            alignment: Alignment.centerLeft,
            child: sample == null
                ? const SizedBox.shrink()
                : _PlayButton(
                    label: sampleLabel,
                    color: palette.surfaceMuted,
                    foreground: palette.text,
                    onPressed: (speaker) {
                      speaker.play(sample);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({
    required this.width,
    required this.alignment,
    required this.child,
  });

  final double width;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Align(
          alignment: alignment,
          heightFactor: 1,
          child: FittedBox(fit: BoxFit.scaleDown, child: child),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.label,
    required this.color,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final Color foreground;
  final void Function(Speaker speaker) onPressed;

  @override
  Widget build(BuildContext context) {
    final speaker = ServicesScope.of(context).speaker;
    return PillButton(
      label: label,
      icon: AppIcons.playFill,
      color: color,
      foreground: foreground,
      compact: true,
      onPressed: () {
        onPressed(speaker);
      },
    );
  }
}
