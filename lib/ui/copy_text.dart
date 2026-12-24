import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/dialogs.dart';

Future<bool> copyText(BuildContext context, String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } on PlatformException {
    if (context.mounted) {
      showNote(context, 'Не получилось скопировать. Попробуй ещё раз.');
    }
    return false;
  }
}
