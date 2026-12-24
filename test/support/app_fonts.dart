import 'dart:io';

import 'package:flutter/services.dart';

const Map<String, List<String>> _families = {
  'ShilaoSans': [
    'assets/fonts/ShilaoSans-Regular.ttf',
    'assets/fonts/ShilaoSans-Medium.ttf',
    'assets/fonts/ShilaoSans-Bold.ttf',
  ],
  'ShilaoDisplay': ['assets/fonts/ShilaoDisplay.ttf'],
  'ShilaoKai': ['assets/fonts/ShilaoKai-Regular.ttf'],
  'PhosphorRegular': ['assets/fonts/Phosphor-Regular.ttf'],
  'PhosphorDuotone': ['assets/fonts/Phosphor-Duotone.ttf'],
  'PhosphorBold': ['assets/fonts/Phosphor-Bold.ttf'],
  'PhosphorFill': ['assets/fonts/Phosphor-Fill.ttf'],
};

Future<void> loadAppFonts() async {
  for (final entry in _families.entries) {
    await _load(entry.key, entry.value.map(File.new).toList());
  }
}

Future<void> _load(String family, List<File> files) async {
  final loader = FontLoader(family);
  for (final file in files) {
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
