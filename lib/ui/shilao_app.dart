import 'package:material_ui/material_ui.dart';

import '../app/opened_app.dart';
import '../app/services.dart';
import '../domain/study_settings.dart';
import 'home_shell.dart';
import 'scene/sea_clock.dart';
import 'screens/welcome_screen.dart';
import 'services_scope.dart';
import 'study_scope.dart';
import 'theme/app_theme_data.dart';
import 'theme/palette.dart';
import 'theme/reading_style.dart';
import 'way_back.dart';

class ShilaoApp extends StatefulWidget {
  const ShilaoApp({super.key, required this.app});

  final OpenedApp app;

  @override
  State<ShilaoApp> createState() {
    return _ShilaoAppState();
  }
}

class _ShilaoAppState extends State<ShilaoApp> {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return ServicesScope(
      services: app.services,
      child: StudyScope(
        controller: app.controller,
        child: Builder(
          builder: (context) {
            final settings = StudyScope.of(context).settings;
            app.services.speaker.rate = settings.speechSpeed == SpeechSpeed.slow
                ? Speaker.slowRate
                : 1;
            return MaterialApp(
              title: 'Shilao',
              debugShowCheckedModeBanner: false,
              navigatorKey: _navigator,
              theme: buildTheme(
                Palette.forTheme(settings.theme),
                ReadingStyle.from(settings),
              ),
              locale: const Locale('ru'),
              supportedLocales: const [Locale('ru')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              builder: (context, page) {
                return WayBack(
                  navigator: _navigator,
                  child: SeaClockScope(
                    moves: settings.movesScenes,
                    child: page!,
                  ),
                );
              },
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
