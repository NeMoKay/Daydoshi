import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'app/opened_app.dart';
import 'app/services.dart';
import 'app/study_controller.dart';
import 'data/local_storage.dart';
import 'platform/microphone_coach.dart';
import 'platform/neural_translator.dart';
import 'platform/sound_speaker.dart';
import 'platform/system_files.dart';
import 'ui/startup.dart';

const Map<String, String> bundledLicenses = {
  'Shilao Sans (Geologica)': 'assets/licenses/geologica.txt',
  'Dela Gothic One': 'assets/licenses/dela_gothic_one.txt',
  'Shilao Kai (LXGW WenKai)': 'assets/licenses/lxgw_wenkai.txt',
  'Phosphor Icons': 'assets/licenses/phosphor.txt',
  'Make Me a Hanzi (Arphic)': 'assets/licenses/arphic.txt',
  'Make Me a Hanzi (Unihan, CJKlib)': 'assets/licenses/lgpl.txt',
  'Audio-CMN, Lingua Libre': 'assets/licenses/recordings.txt',
  'Kokoro, sherpa-onnx, OPUS-MT en-ru': 'assets/licenses/apache.txt',
  'OPUS-MT zh-en (Helsinki-NLP)': 'assets/licenses/opus_mt.txt',
  'ONNX Runtime (Microsoft)': 'assets/licenses/onnxruntime.txt',
};

Stream<LicenseEntry> loadBundledLicenses() async* {
  for (final entry in bundledLicenses.entries) {
    final text = await rootBundle.loadString(entry.value);
    yield LicenseEntryWithLineBreaks([entry.key], text);
  }
}

Future<OpenedApp> openApp() async {
  final folder = await getApplicationSupportDirectory();
  final storage = await LocalStorage.open(folder: folder, assets: rootBundle);
  return OpenedApp(
    controller: StudyController(
      content: storage.content,
      progress: storage.progress,
    ),
    services: AppServices(
      speaker: SoundSpeaker(),
      files: const SystemFiles(),
      coach: MicrophoneCoach(folder: folder, assets: rootBundle),
      translator: NeuralTranslator(assets: rootBundle),
    ),
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(loadBundledLicenses);
  runApp(const Startup(open: openApp));
}
