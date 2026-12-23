import 'package:material_ui/material_ui.dart';

import '../app/study_controller.dart';
import 'home_shell.dart';
import 'screens/welcome_screen.dart';
import 'study_scope.dart';
import 'theme/app_theme_data.dart';
import 'theme/palette.dart';

class DaydoshiApp extends StatelessWidget {
  const DaydoshiApp({super.key, required this.controller});

  final StudyController controller;

  @override
  Widget build(BuildContext context) {
    return StudyScope(
      controller: controller,
      child: Builder(
        builder: (context) {
          final settings = StudyScope.of(context).settings;
          return MaterialApp(
            title: 'Daydoshi',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Palette.forTheme(settings.theme)),
            locale: const Locale('ru'),
            supportedLocales: const [Locale('ru')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: settings.onboarded
                ? const HomeShell()
                : const WelcomeScreen(),
          );
        },
      ),
    );
  }
}
