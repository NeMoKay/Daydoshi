import 'dart:io';

import 'package:shilao/app/study_controller.dart';
import 'package:shilao/data/local_storage.dart';
import 'package:flutter/services.dart';

class FileAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

class TestClock {
  TestClock(this.now);

  DateTime now;

  DateTime call() {
    return now;
  }

  void advance(Duration duration) {
    now = now.add(duration);
  }
}

class TestStorage {
  TestStorage._(this.folder, this.clock);

  static Future<TestStorage> create({DateTime? now, File? progress}) async {
    final folder = await Directory.systemTemp.createTemp('shilao_test_');
    await progress?.copy('${folder.path}/${LocalStorage.progressFileName}');
    final storage = TestStorage._(
      folder,
      TestClock(now ?? DateTime(2026, 12, 24, 12)),
    );
    await storage.reopen();
    return storage;
  }

  final Directory folder;
  final TestClock clock;
  LocalStorage? _storage;
  late StudyController controller;

  LocalStorage get storage {
    return _storage!;
  }

  Future<void> reopen() async {
    _storage?.close();
    _storage = await LocalStorage.open(folder: folder, assets: FileAssets());
    controller = StudyController(
      content: storage.content,
      progress: storage.progress,
      clock: clock.call,
    );
  }

  Future<void> dispose() async {
    storage.close();
    await folder.delete(recursive: true);
  }
}
