import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'app/study_controller.dart';
import 'data/local_storage.dart';
import 'ui/startup.dart';

const Map<String, String> fontLicenses = {
  'Onest': 'assets/licenses/onest.txt',
  'Unbounded': 'assets/licenses/unbounded.txt',
  'Daydoshi Kai (LXGW WenKai)': 'assets/licenses/lxgw_wenkai.txt',
};

Stream<LicenseEntry> loadFontLicenses() async* {
  for (final entry in fontLicenses.entries) {
    final text = await rootBundle.loadString(entry.value);
    yield LicenseEntryWithLineBreaks([entry.key], text);
  }
}

Future<StudyController> openController() async {
  final folder = await getApplicationSupportDirectory();
  final storage = await LocalStorage.open(folder: folder, assets: rootBundle);
  return StudyController(content: storage.content, progress: storage.progress);
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(loadFontLicenses);
  runApp(const Startup(open: openController));
}
