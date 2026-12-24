import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

void copyThroughPage() {
  web.window.navigator.clipboard.setProperty(
    'writeText'.toJS,
    ((JSString text) {
      return _write(text.toDart).toJS;
    }).toJS,
  );
}

Future<void> _write(String text) async {
  final focused = web.document.activeElement;
  final field = web.HTMLTextAreaElement()
    ..value = text
    ..readOnly = true;
  field.style
    ..position = 'fixed'
    ..opacity = '0';
  web.document.body!.append(field);
  field.select();
  final isCopied = web.document.execCommand('copy');
  field.remove();
  if (focused != null && focused.isA<web.HTMLElement>()) {
    (focused as web.HTMLElement).focus(web.FocusOptions(preventScroll: true));
  }
  if (!isCopied) {
    throw StateError('Браузер не разрешил копирование');
  }
}
