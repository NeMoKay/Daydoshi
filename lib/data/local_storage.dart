import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

import 'content_repository.dart';
import 'progress_repository.dart';

class LocalStorage {
  const LocalStorage({required this.content, required this.progress});

  static const String contentAsset = 'assets/data/content.db.gz';
  static const String versionAsset = 'assets/data/content_version.txt';
  static const String progressFileName = 'progress.db';

  final ContentRepository content;
  final ProgressRepository progress;

  static Future<LocalStorage> open({
    required Directory folder,
    required AssetBundle assets,
  }) async {
    await folder.create(recursive: true);
    final contentFile = await _unpackContent(folder, assets);
    final content = sqlite3.open(contentFile.path, mode: OpenMode.readOnly);
    final progress = sqlite3.open(path.join(folder.path, progressFileName));
    return LocalStorage(
      content: ContentRepository(content),
      progress: ProgressRepository(progress),
    );
  }

  static Future<File> _unpackContent(
    Directory folder,
    AssetBundle assets,
  ) async {
    final version = (await assets.loadString(versionAsset)).trim();
    final target = File(path.join(folder.path, 'content-$version.db'));
    if (await target.exists()) {
      return target;
    }
    await _removeOldContent(folder);
    final packed = await assets.load(contentAsset);
    final bytes = packed.buffer.asUint8List(
      packed.offsetInBytes,
      packed.lengthInBytes,
    );
    final temporaryPath = '${target.path}.part';
    await Isolate.run(() {
      File(temporaryPath).writeAsBytesSync(gzip.decode(bytes), flush: true);
    });
    return File(temporaryPath).rename(target.path);
  }

  static Future<void> _removeOldContent(Directory folder) async {
    await for (final entity in folder.list()) {
      final name = path.basename(entity.path);
      if (entity is File && name.startsWith('content-')) {
        await entity.delete();
      }
    }
  }

  void close() {
    content.close();
    progress.close();
  }
}
