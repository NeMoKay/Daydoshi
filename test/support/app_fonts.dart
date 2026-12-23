import 'dart:io';

import 'package:flutter/services.dart';

const Map<String, String> _families = {
  'Onest': 'assets/fonts/Onest.ttf',
  'Unbounded': 'assets/fonts/Unbounded.ttf',
  'DaydoshiKai': 'assets/fonts/DaydoshiKai-Regular.ttf',
};

Future<void> loadAppFonts() async {
  for (final entry in _families.entries) {
    await _load(entry.key, File(entry.value));
  }
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  await _load(
    'MaterialIcons',
    File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf',
    ),
  );
}

Future<void> _load(String family, File file) async {
  final bytes = await file.readAsBytes();
  final loader = FontLoader(family);
  loader.addFont(Future.value(ByteData.sublistView(bytes)));
  await loader.load();
}
