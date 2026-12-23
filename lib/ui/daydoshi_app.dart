import 'package:material_ui/material_ui.dart';

import '../app/opened_app.dart';
import 'home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services_scope.dart';
import 'study_scope.dart';
import 'theme/app_theme_data.dart';
import 'theme/palette.dart';
import 'theme/reading_style.dart';

class DaydoshiApp extends StatelessWidget {
  const DaydoshiApp({super.key, required this.app});

  final OpenedApp app;

  @override
  Widget build(BuildContext context) {
    return ServicesScope(
      services: app.services,
      child: StudyScope(
        controller: app.controller,
        child: Builder(
          builder: (context) {
            final settings = StudyScope.of(context).settings;
            return MaterialApp(
              title: 'Daydoshi',
              debugShowCheckedModeBanner: false,
              theme: buildTheme(
                Palette.forTheme(settings.theme),
                ReadingStyle.from(settings),
              ),
              locale: const Locale('ru'),
              supportedLocales: const [Locale('ru')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: settings.onboarded
                  ? const HomeShell()
                  : const WelcomeScreen(),
            );
          },
        ),
      ),
    );
  }
}
