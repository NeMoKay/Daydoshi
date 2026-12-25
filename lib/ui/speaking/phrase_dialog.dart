import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/spoken_phrase.dart';
import '../services_scope.dart';
import '../study_scope.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import 'phrase_card.dart';
import 'voice_check.dart';

Future<void> showPhraseDialog(
  BuildContext context, {
  required SpokenPhrase phrase,
  required String translation,
  String title = 'Скажи фразу',
  String invitation = 'Сказать фразу',
  String? topic,
  String? asset,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return _PhraseDialog(
        phrase: phrase,
        translation: translation,
        title: title,
        invitation: invitation,
        topic: topic,
        asset: asset,
      );
    },
  );
}

class _PhraseDialog extends StatefulWidget {
  const _PhraseDialog({
    required this.phrase,
    required this.translation,
    required this.title,
    required this.invitation,
    required this.topic,
    required this.asset,
  });

  final SpokenPhrase phrase;
  final String translation;
  final String title;
  final String invitation;
  final String? topic;
  final String? asset;

  @override
  State<_PhraseDialog> createState() {
    return _PhraseDialogState();
  }
}

class _PhraseDialogState extends State<_PhraseDialog> {
  static const double _width = 760;
  static const double _height = 640;
  static const double _margin = 48;

  VoiceCheck? _check;
  Speaker? _speaker;
  bool _passed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = ServicesScope.of(context);
    final coach = services.coach;
    _speaker = services.speaker;
    if (coach != null) {
      _check ??= VoiceCheck(
        coach: coach,
        speaker: services.speaker,
        invitation: 'Нажми и прочитай вслух',
        onHeard: (report) {
          _remember(passed: report.isGood);
        },
      );
    }
  }

  @override
  void dispose() {
    _check?.dispose();
    _speaker?.stop();
    super.dispose();
  }

  void _remember({required bool passed}) {
    final topic = widget.topic;
    if (!passed || _passed || topic == null) {
      return;
    }
    _passed = true;
    StudyScope.of(context)
        .recordPractice(PracticeKind.speaking, topic: topic, passed: true);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final asset = widget.asset;
    if (event.logicalKey == LogicalKeyboardKey.space) {
      _check?.toggle(widget.phrase.spoken);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyR && asset != null) {
      _speaker?.play(asset);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyS && asset != null) {
      _speaker?.play(asset, rate: Speaker.slowRate);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final window = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: Focus(
        autofocus: true,
        onKeyEvent: _handleKey,
        child: SizedBox(
          width: _width,
          height: min(_height, window.height - _margin),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: AppText.title(context).copyWith(fontSize: 20),
                      ),
                    ),
                    RoundIconButton(
                      icon: AppIcons.x,
                      tooltip: 'Закрыть',
                      color: palette.surfaceMuted,
                      foreground: palette.text,
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PhraseCard(
                  phrase: widget.phrase,
                  translation: widget.translation,
                  asset: widget.asset,
                  check: _check,
                  invitation: widget.invitation,
                  background: palette.surface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
