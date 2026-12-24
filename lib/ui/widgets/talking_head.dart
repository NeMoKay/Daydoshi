import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../services_scope.dart';
import 'laughing_face.dart';

Future<void> showTalkingHead(BuildContext context, String asset) {
  return showGeneralDialog<void>(
    context: context,
    barrierColor: const Color(0x8A000000),
    transitionDuration: const Duration(milliseconds: 460),
    pageBuilder: (context, entrance, exit) {
      return TalkingHead(asset: asset);
    },
    transitionBuilder: (context, entrance, exit, child) {
      final jump = CurvedAnimation(
        parent: entrance,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(jump),
        child: child,
      );
    },
  );
}

class TalkingHead extends StatefulWidget {
  const TalkingHead({super.key, required this.asset});

  final String asset;

  @override
  State<TalkingHead> createState() {
    return _TalkingHeadState();
  }
}

class _TalkingHeadState extends State<TalkingHead>
    with SingleTickerProviderStateMixin {
  static const Duration _calm = Duration(milliseconds: 700);
  static const Duration _cycle = Duration(milliseconds: 1560);
  static const int _syllables = 6;
  static const double _smile = 0.6;

  late final AnimationController _speech = AnimationController(
    vsync: this,
    duration: _cycle,
  );
  Speaker? _speaker;
  Timer? _guard;

  @override
  void initState() {
    super.initState();
    _waitForCalm();
    WidgetsBinding.instance.addPostFrameCallback((timing) {
      if (mounted) {
        _say();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final speaker = ServicesScope.of(context).speaker;
    if (!identical(speaker, _speaker)) {
      _speaker?.playing.removeListener(_follow);
      _speaker = speaker;
      speaker.playing.addListener(_follow);
    }
  }

  @override
  void dispose() {
    _guard?.cancel();
    _speaker?.playing.removeListener(_follow);
    _speech.dispose();
    super.dispose();
  }

  void _waitForCalm() {
    _guard?.cancel();
    _guard = Timer(_calm, () {
      _guard = null;
    });
  }

  void _say() {
    _speaker?.play(widget.asset);
  }

  void _follow() {
    if (_speaker?.playing.value == widget.asset) {
      _speech.repeat();
    } else {
      _speech
        ..stop()
        ..value = 0;
    }
  }

  void _close() {
    if (_guard != null) {
      _waitForCalm();
      return;
    }
    _speaker?.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final height = min(600.0, MediaQuery.sizeOf(context).height * 0.76);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _close},
      child: Focus(
        autofocus: true,
        child: Semantics(
          label: 'Закрыть',
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Semantics(
                label: 'Сказать ещё раз',
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _say,
                  child: AnimatedBuilder(
                    animation: _speech,
                    builder: (context, child) {
                      return _buildFace(height);
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFace(double height) {
    if (!_speech.isAnimating) {
      return LaughingFace(mouth: _smile, squint: 0.75, height: height);
    }
    final beat = _speech.value * _syllables * pi;
    final open = sin(beat).abs();
    return Transform.rotate(
      angle: sin(_speech.value * 4 * pi) * 0.035,
      alignment: Alignment.bottomCenter,
      child: Transform.translate(
        offset: Offset(0, -open * 7),
        child: LaughingFace(
          mouth: 0.08 + open * 0.92,
          squint: 0.25 + 0.3 * sin(_speech.value * 2 * pi).abs(),
          height: height,
        ),
      ),
    );
  }
}
