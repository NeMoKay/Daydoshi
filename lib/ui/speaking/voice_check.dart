import 'package:flutter/foundation.dart';

import '../../app/services.dart';
import '../../domain/pronunciation.dart';
import '../../domain/syllable.dart';

enum VoicePhase { ready, listening, thinking }

class VoiceCheck extends ChangeNotifier {
  VoiceCheck({
    required this.coach,
    required this.speaker,
    required this.invitation,
    required this.onHeard,
  }) : _message = invitation;

  final PronunciationCoach coach;
  final Speaker speaker;
  final String invitation;
  final ValueChanged<PronunciationReport> onHeard;

  VoicePhase _phase = VoicePhase.ready;
  PronunciationAttempt? _attempt;
  List<Syllable> _expected = const [];
  String _message;
  int _round = 0;

  VoicePhase get phase {
    return _phase;
  }

  PronunciationAttempt? get attempt {
    return _attempt;
  }

  PronunciationReport? get report {
    return _attempt?.report;
  }

  String get message {
    return _message;
  }

  Future<void> toggle(List<Syllable> expected) async {
    switch (_phase) {
      case VoicePhase.ready:
        _expected = expected;
        await _listen();
      case VoicePhase.listening:
        await _finish();
      case VoicePhase.thinking:
        return;
    }
  }

  void reset() {
    _round += 1;
    coach.cancel();
    _attempt = null;
    _show(VoicePhase.ready, invitation);
  }

  @override
  void dispose() {
    _round += 1;
    coach.cancel();
    super.dispose();
  }

  void _show(VoicePhase phase, String message) {
    _phase = phase;
    _message = message;
    notifyListeners();
  }

  Future<void> _listen() async {
    final round = _round;
    _attempt = null;
    _show(VoicePhase.thinking, '');
    await speaker.stop();
    if (round != _round) {
      return;
    }
    try {
      final started = await coach.start(
        syllables: _expected.length,
        onSilence: _finish,
      );
      if (round != _round) {
        await coach.cancel();
        return;
      }
      if (started) {
        _show(VoicePhase.listening, 'Слушаю…');
      } else {
        _show(
          VoicePhase.ready,
          'Нет доступа к микрофону. Разреши его в настройках системы.',
        );
      }
    } on Exception catch (error) {
      debugPrint('Микрофон не включился: $error');
      if (round == _round) {
        _show(
          VoicePhase.ready,
          'Микрофон не включился. Проверь, подключён ли он.',
        );
      }
    }
  }

  Future<void> _finish() async {
    if (_phase != VoicePhase.listening) {
      return;
    }
    final round = _round;
    _show(VoicePhase.thinking, 'Проверяю…');
    try {
      final attempt = await coach.finish(_expected);
      if (round != _round) {
        return;
      }
      final report = attempt.report;
      _attempt = attempt;
      _show(
        VoicePhase.ready,
        report == null
            ? 'Не получилось расслышать. Скажи громче и ближе к микрофону.'
            : 'Нажми, чтобы сказать ещё раз',
      );
      if (report != null) {
        onHeard(report);
      }
    } on Exception catch (error) {
      debugPrint('Произношение не проверено: $error');
      if (round == _round) {
        _show(VoicePhase.ready, 'Не получилось проверить. Попробуй ещё раз.');
      }
    }
  }
}
