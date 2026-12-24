import 'package:material_ui/material_ui.dart';

import '../../domain/achievements.dart';
import '../study_scope.dart';
import '../theme/app_theme_data.dart';
import '../widgets/seal_stamp.dart';

class NewSeals extends StatefulWidget {
  const NewSeals({super.key});

  @override
  State<NewSeals> createState() {
    return _NewSealsState();
  }
}

class _NewSealsState extends State<NewSeals> {
  static const int _shown = 4;

  List<Achievement> _earned = const [];
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) {
      return;
    }
    _asked = true;
    final controller = StudyScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final earned = controller.collectSeals();
      if (mounted && earned.isNotEmpty) {
        setState(() {
          _earned = earned;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_earned.isEmpty) {
      return const SizedBox();
    }
    final hidden = _earned.length - _shown;
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _earned.length == 1 ? 'Новая печать' : 'Новые печати',
            style: AppText.heading(context, size: 17),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 18,
            runSpacing: 14,
            children: [
              for (final (index, seal) in _earned.take(_shown).indexed)
                Tooltip(
                  message: seal.description,
                  child: SizedBox(
                    width: 88,
                    child: Column(
                      children: [
                        PressedSeal(
                          delay: Duration(milliseconds: 500 + index * 140),
                          child: SealStamp(
                            text: seal.sign,
                            size: 66,
                            angle: index.isEven ? -0.05 : 0.06,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          seal.title,
                          textAlign: TextAlign.center,
                          style: AppText.muted(context).copyWith(height: 1.15),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (hidden > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'И ещё $hidden. Все печати лежат на вкладке «прогресс».',
                style: AppText.muted(context),
              ),
            ),
        ],
      ),
    );
  }
}
