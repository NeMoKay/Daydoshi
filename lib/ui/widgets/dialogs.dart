import 'package:material_ui/material_ui.dart';

import '../theme/app_theme_data.dart';
import '../theme/palette.dart';
import 'pressable.dart';

void showNote(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text, textAlign: TextAlign.center)));
}

class SoftDialog extends StatelessWidget {
  const SoftDialog({
    super.key,
    required this.title,
    required this.children,
    this.width = 420,
  });

  final String title;
  final List<Widget> children;
  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(36)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.display(context, size: 23),
              ),
              const SizedBox(height: 16),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class DialogButton extends StatelessWidget {
  const DialogButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.dangerous = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  final bool dangerous;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final color = primary ? palette.strong : palette.surfaceMuted;
    final foreground = primary ? palette.onStrong : palette.text;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Opacity(
        opacity: onPressed == null ? 0.45 : 1,
        child: Pressable(
          onPressed: onPressed,
          color: color,
          radius: 26,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppText.body(
              context,
            ).copyWith(color: dangerous ? const Color(0xFFD92D3A) : foreground),
          ),
        ),
      ),
    );
  }
}

Future<T?> chooseOption<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  T? selected,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) {
      return SoftDialog(
        title: title,
        width: 380,
        children: [
          for (final entry in options.entries)
            DialogButton(
              label: entry.value,
              primary: entry.key == selected,
              onPressed: () {
                Navigator.of(context).pop(entry.key);
              },
            ),
          DialogButton(
            label: 'Отменить',
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      );
    },
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) {
      return SoftDialog(
        title: title,
        children: [
          Text(
            description,
            textAlign: TextAlign.center,
            style: AppText.body(context),
          ),
          const SizedBox(height: 8),
          DialogButton(
            label: action,
            dangerous: true,
            onPressed: () {
              Navigator.of(context).pop(true);
            },
          ),
          DialogButton(
            label: 'Отменить',
            onPressed: () {
              Navigator.of(context).pop(false);
            },
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

Future<String?> askText(
  BuildContext context, {
  required String title,
  required String hint,
  required String action,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return _TextDialog(
        title: title,
        hint: hint,
        action: action,
        initial: initial,
      );
    },
  );
}

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.hint,
    required this.action,
    required this.initial,
  });

  final String title;
  final String hint;
  final String action;
  final String initial;

  @override
  State<_TextDialog> createState() {
    return _TextDialogState();
  }
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _text.text.trim();
    if (text.isNotEmpty) {
      Navigator.of(context).pop(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _text,
      builder: (context, child) {
        return SoftDialog(
          title: widget.title,
          children: [
            SoftTextField(
              controller: _text,
              hint: widget.hint,
              autofocus: true,
              onSubmitted: _submit,
            ),
            DialogButton(
              label: widget.action,
              primary: true,
              onPressed: _text.text.trim().isEmpty ? null : _submit,
            ),
            DialogButton(
              label: 'Отменить',
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class SoftTextField extends StatelessWidget {
  const SoftTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.autofocus = false,
    this.lines = 1,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final bool autofocus;
  final int lines;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: palette.surface, width: 2),
    );
    return TextField(
      controller: controller,
      autofocus: autofocus,
      minLines: lines,
      maxLines: lines,
      style: AppText.body(context),
      cursorColor: palette.text,
      onSubmitted: (value) {
        onSubmitted?.call();
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppText.muted(context).copyWith(fontSize: 15),
        hintMaxLines: lines,
        filled: true,
        fillColor: palette.surface,
        hoverColor: palette.surface,
        contentPadding: const EdgeInsets.all(18),
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: palette.strong, width: 2),
        ),
      ),
    );
  }
}
