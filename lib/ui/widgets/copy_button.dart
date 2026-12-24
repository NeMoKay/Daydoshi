import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../copy_text.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';
import 'pressable.dart';

class CopyButton extends StatefulWidget {
  const CopyButton({
    super.key,
    required this.text,
    this.tooltip = 'Скопировать предложение',
    this.size = 38,
    this.color,
  });

  final String text;
  final String tooltip;
  final double size;
  final Color? color;

  @override
  State<CopyButton> createState() {
    return _CopyButtonState();
  }
}

class _CopyButtonState extends State<CopyButton> {
  static const Duration _noteTime = Duration(milliseconds: 1400);

  Timer? _timer;
  bool _copied = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    final isCopied = await copyText(context, widget.text);
    if (!isCopied || !mounted) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(_noteTime, () {
      setState(() {
        _copied = false;
      });
    });
    setState(() {
      _copied = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return RoundIconButton(
      icon: _copied ? AppIcons.check : AppIcons.copy,
      tooltip: _copied ? 'Скопировано' : widget.tooltip,
      size: widget.size,
      color: widget.color ?? palette.surfaceMuted,
      foreground: palette.text,
      onPressed: _copy,
    );
  }
}
