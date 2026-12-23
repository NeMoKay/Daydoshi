import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';
import 'package:web/web.dart' as web;

import '../app/study_controller.dart';
import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../ui/startup.dart';

const String contentAsset = 'assets/data/content.db.gz';
const String contentPath = '/content.db';
const String progressPath = '/progress.db';
const String progressFiles = 'daydoshi-progress';

Future<Uint8List> unpack(ByteData packed) async {
  final bytes = packed.buffer.asUint8List(
    packed.offsetInBytes,
    packed.lengthInBytes,
  );
  final source = web.Response(bytes.toJS).body!;
  final unpacked = source.pipeThrough(
    web.DecompressionStream('gzip') as web.ReadableWritablePair,
  );
  final buffer = await web.Response(unpacked).arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

Future<StudyController> openInBrowser() async {
  final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  final progressStorage = await IndexedDbFileSystem.open(dbName: progressFiles);
  final contentStorage = InMemoryFileSystem(name: 'content');
  contentStorage.fileData[contentPath] = Uint8Buffer()
    ..addAll(await unpack(await rootBundle.load(contentAsset)));
  sqlite.registerVirtualFileSystem(progressStorage, makeDefault: true);
  sqlite.registerVirtualFileSystem(contentStorage);
  return StudyController(
    content: ContentRepository(
      sqlite.open(contentPath, vfs: contentStorage.name),
    ),
    progress: ProgressRepository(sqlite.open(progressPath)),
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Startup(open: openInBrowser));
}
