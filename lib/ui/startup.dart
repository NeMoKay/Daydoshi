import 'package:material_ui/material_ui.dart';

import '../app/opened_app.dart';
import '../domain/study_settings.dart';
import 'daydoshi_app.dart';
import 'theme/app_theme_data.dart';
import 'theme/palette.dart';
import 'theme/reading_style.dart';
import 'widgets/paper_boat.dart';
import 'widgets/pressable.dart';

class Startup extends StatefulWidget {
  const Startup({super.key, required this.open});

  final Future<OpenedApp> Function() open;

  @override
  State<Startup> createState() {
    return _StartupState();
  }
}

class _StartupState extends State<Startup> {
  late Future<OpenedApp> _opening = widget.open();

  void _retry() {
    setState(() {
      _opening = widget.open();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<OpenedApp>(
      future: _opening,
      builder: (context, snapshot) {
        final app = snapshot.data;
        if (app != null) {
          return DaydoshiApp(app: app);
        }
        final failed = snapshot.connectionState == ConnectionState.done;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildTheme(
            Palette.mint,
            ReadingStyle.from(const StudySettings()),
          ),
          home: Scaffold(
            body: Center(
              child: failed
                  ? _StartupError(details: '${snapshot.error}', onRetry: _retry)
                  : const _StartupProgress(),
            ),
          ),
        );
      },
    );
  }
}

class _StartupProgress extends StatelessWidget {
  const _StartupProgress();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PaperBoat(),
        const SizedBox(height: 22),
        Text('Открываю словарь', style: AppText.body(context)),
      ],
    );
  }
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.details, required this.onRetry});

  final String details;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Не удалось открыть данные',
            style: AppText.display(context, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            'Проверь, что на диске есть 100 МБ свободного места, '
            'и попробуй ещё раз.',
            textAlign: TextAlign.center,
            style: AppText.body(context),
          ),
          const SizedBox(height: 12),
          SelectableText(details, style: AppText.muted(context)),
          const SizedBox(height: 24),
          PillButton(
            label: 'Попробовать ещё раз',
            color: palette.accent,
            foreground: palette.onAccent,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
