import 'package:material_ui/material_ui.dart';

import '../plural.dart';
import '../theme/app_theme_data.dart';
import 'paper_boat.dart';

class BountyPoster extends StatelessWidget {
  const BountyPoster({super.key, required this.learnedWords});

  static const double width = 280;
  static const int rewardPerWord = 1000000;
  static const Color _paper = Color(0xFFEBD7AF);
  static const Color _ink = Color(0xFF3B2314);

  final int learnedWords;

  @override
  Widget build(BuildContext context) {
    final reward = groupedNumber(learnedWords * rewardPerWord);
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            child: Text(
              'РАЗЫСКИВАЕТСЯ',
              style: AppText.display(context, size: 20).copyWith(color: _ink),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFB3161F),
              border: Border.all(color: _ink, width: 3),
            ),
            child: const Center(child: PaperBoat(width: 136)),
          ),
          const SizedBox(height: 14),
          Text(
            'SHILAO',
            style: AppText.display(context, size: 24).copyWith(color: _ink),
          ),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(
              '$reward белли',
              style: AppText.title(context).copyWith(fontSize: 21, color: _ink),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Миллион за каждое выученное слово',
            textAlign: TextAlign.center,
            style: AppText.muted(context).copyWith(fontSize: 13, color: _ink),
          ),
        ],
      ),
    );
  }
}
