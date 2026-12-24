import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';
import 'package:web/web.dart' as web;

import '../app/opened_app.dart';
import '../app/services.dart';
import '../app/study_controller.dart';
import '../data/content_repository.dart';
import '../data/progress_repository.dart';
import '../platform/sound_speaker.dart';
import '../platform/system_files.dart';
import '../ui/startup.dart';
import 'web_clipboard.dart';
import 'web_translator.dart';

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

Future<OpenedApp> openInBrowser() async {
  final sqlite = await WasmSqlite3.loadFromUrl(Uri.parse('sqlite3.wasm'));
  final progressStorage = await IndexedDbFileSystem.open(dbName: progressFiles);
  final contentStorage = InMemoryFileSystem(name: 'content');
  contentStorage.fileData[contentPath] = Uint8Buffer()
    ..addAll(await unpack(await rootBundle.load(contentAsset)));
  sqlite.registerVirtualFileSystem(progressStorage, makeDefault: true);
  sqlite.registerVirtualFileSystem(contentStorage);
  return OpenedApp(
    controller: StudyController(
      content: ContentRepository(
        sqlite.open(contentPath, vfs: contentStorage.name),
      ),
      progress: ProgressRepository(sqlite.open(progressPath)),
    ),
    services: AppServices(
      speaker: SoundSpeaker(),
      files: const SystemFiles(),
      translator: WebTranslator(assets: rootBundle),
    ),
  );
}

class DesktopFrame extends StatelessWidget {
  const DesktopFrame({super.key, required this.child});

  static const double minimumWidth = 940;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final window = MediaQueryData.fromView(View.of(context));
    if (window.size.width >= minimumWidth || window.size.isEmpty) {
      return child;
    }
    final scale = minimumWidth / window.size.width;
    final size = window.size * scale;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: FittedBox(
        child: SizedBox.fromSize(
          size: size,
          child: MediaQuery(
            data: window.copyWith(
              size: size,
              devicePixelRatio: window.devicePixelRatio / scale,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  copyThroughPage();
  runApp(const DesktopFrame(child: Startup(open: openInBrowser)));
}
