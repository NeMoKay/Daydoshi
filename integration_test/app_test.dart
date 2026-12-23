import 'dart:io';

import 'package:daydoshi/data/local_storage.dart';
import 'package:daydoshi/main.dart' as app;
import 'package:daydoshi/ui/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 300; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Не появилось за 30 секунд: $finder');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('настоящее приложение открывается и сохраняет ответ', (
    tester,
  ) async {
    app.main();
    final start = find.text('Начать учиться');
    await waitFor(tester, start);
    await tester.tap(start);
    await waitFor(tester, find.byType(HomeShell));

    await tester.tap(find.text('Учить значение'));
    await waitFor(tester, find.text('Показать ответ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Показать ответ'));
    await tester.pumpAndSettle();

    final folder = await getApplicationSupportDirectory();
    final progress = File(
      path.join(folder.path, LocalStorage.progressFileName),
    );
    expect(progress.existsSync(), isTrue);
    expect(progress.lengthSync(), greaterThan(0));
  });
}
