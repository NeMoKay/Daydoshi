import 'dart:io';

import 'package:flutter/services.dart';

const Map<String, List<String>> _families = {
  'DaydoshiSans': [
    'assets/fonts/DaydoshiSans-Regular.ttf',
    'assets/fonts/DaydoshiSans-Medium.ttf',
    'assets/fonts/DaydoshiSans-Bold.ttf',
  ],
  'Unbounded': ['assets/fonts/Unbounded.ttf'],
  'DaydoshiKai': ['assets/fonts/DaydoshiKai-Regular.ttf'],
  'PhosphorLight': ['assets/fonts/Phosphor-Light.ttf'],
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
