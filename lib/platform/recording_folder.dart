import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

class RecordingFolder {
  const RecordingFolder(this.folder);

  final Directory folder;

  Future<String> save(Uint8List wave) async {
    await folder.create(recursive: true);
    await _removeOld();
    final name = '${DateTime.now().microsecondsSinceEpoch}.wav';
    final file = File(path.join(folder.path, name));
    await file.writeAsBytes(wave, flush: true);
    return file.path;
  }

  Future<void> _removeOld() async {
    await for (final entity in folder.list()) {
      try {
        await entity.delete();
      } on FileSystemException catch (error) {
        debugPrint('Старая запись ещё занята: ${error.path}');
      }
    }
  }
}
