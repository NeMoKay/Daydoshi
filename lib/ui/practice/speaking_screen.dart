import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../domain/practice/practice_log.dart';
import '../../domain/practice/speaking_exercise.dart';
import '../../domain/pronunciation.dart';
import '../services_scope.dart';
import '../speaking/phrase_card.dart';
import '../speaking/voice_check.dart';
import '../study_scope.dart';
import '../theme/palette.dart';
import '../widgets/pressable.dart';
import 'practice_summary.dart';
import 'trainer_frame.dart';

Future<void> openSpeaking(BuildContext context, {required int level}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) {
        return SpeakingScreen(level: level);
      },
    ),
  );
}

class SpeakingScreen extends StatefulWidget {
  const SpeakingScreen({super.key, required this.level});

  final int level;

  @override
  State<SpeakingScreen> createState() {
    return _SpeakingScreenState();
  }
}

class _SpeakingScreenState extends State<SpeakingScreen> {
  List<SpeakingExercise> _exercises = const [];
  VoiceCheck? _check;
  Speaker? _speaker;
  int _index = 0;
  int _right = 0;
  int _combo = 0;
  bool? _passed;
  bool _started = false;

  SpeakingExercise? get _exercise {
    return _index < _exercises.length ? _exercises[_index] : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    final services = ServicesScope.of(context);
    final coach = services.coach;
    _speaker = services.speaker;
    if (coach != null) {
      _check = VoiceCheck(
        coach: coach,
        speaker: services.speaker,
        invitation: 'Нажми и прочитай вслух',
        onHeard: _hear,
      );
    }
    _begin();
  }

  @override
  void dispose() {
    _check?.dispose();
    super.dispose();
  }

  void _begin() {
    _exercises = StudyScope.of(context).practice.speaking(widget.level);
    _index = 0;
    _right = 0;
    _combo = 0;
    _passed = null;
  }

  void _hear(PronunciationReport report) {
    if (_passed ?? false) {
      return;
    }
    setState(() {
      _passed = report.isGood;
      if (report.isGood) {
        _right += 1;
        _combo += 1;
      } else {
        _combo = 0;
      }
    });
    if (report.isGood) {
      _remember(passed: true);
    }
  }

  void _remember({required bool passed}) {
    StudyScope.of(context).recordPractice(
      PracticeKind.speaking,
      topic: '${_exercise!.example.wordId}',
      passed: passed,
    );
  }

  void _next() {
    if (_passed == false) {
      _remember(passed: false);
    }
    _speaker?.stop();
    _check?.reset();
    setState(() {
      _index += 1;
      _passed = null;
    });
  }

  void _speak({double? rate}) {
    final exercise = _exercise;
    if (exercise != null) {
      _speaker?.play(SpeechAssets.example(exercise.example), rate: rate);
    }
  }

  bool _handleKey(LogicalKeyboardKey key) {
    final exercise = _exercise;
    if (exercise == null) {
      return false;
    }
    if (key == LogicalKeyboardKey.space) {
      _check?.toggle(exercise.phrase.spoken);
      return true;
    }
    if (key == LogicalKeyboardKey.enter) {
      _next();
      return true;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _speak();
      return true;
    }
    if (key == LogicalKeyboardKey.keyS) {
      _speak(rate: Speaker.slowRate);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final exercise = _exercise;
    if (exercise == null) {
      final controller = StudyScope.of(context);
      return Scaffold(
        body: PracticeSummary(
          right: _right,
          total: _exercises.length,
          words: [
            for (final exercise in _exercises)
              ?controller.wordById(exercise.example.wordId),
          ],
          onAgain: () {
            setState(_begin);
          },
        ),
      );
    }
    final canSkip = _check != null && _passed == null;
    return Scaffold(
      body: TrainerFrame(
        title: 'Скажи фразу',
        position: _index + 1,
        total: _exercises.length,
        passed: _index,
        combo: _combo,
        step: _index,
        width: 820,
        onKey: _handleKey,
        card: PhraseCard(
          phrase: exercise.phrase,
          translation: exercise.example.translation,
          asset: SpeechAssets.example(exercise.example),
          check: _check,
        ),
        controls: PillButton(
          label: canSkip ? 'Пропустить' : 'Дальше',
          color: canSkip ? palette.surface : palette.strong,
          foreground: canSkip ? palette.text : palette.onStrong,
          onPressed: _next,
        ),
      ),
    );
  }
}
