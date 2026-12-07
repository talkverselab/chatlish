import 'package:flutter/material.dart';
import '../l10n/tr.dart';
import '../theme/app_colors.dart';

/// 발음 점수(서버 1~5)를 네 단계 엄지로 보여 준다: 5 = 👍👍, 4 = 👍, 3 = 👎, 2 이하 = 👎👎.
/// 3 이하에서 "말하려던 문장" 후보가 나오므로 엄지 아래와 후보 카드가 같이 보인다.
bool pronGood(int score) => score >= 4;
int pronThumbCount(int score) => (score >= 5 || score <= 2) ? 2 : 1;

String pronLabel(int score) {
  if (score >= 5) {
    return tr('발음이 아주 또렷해요', 'Very clear', ja: 'とてもはっきり', zh: '非常清楚', tw: '非常清楚');
  }
  if (score == 4) {
    return tr('발음이 잘 들려요', 'Clear', ja: 'よく聞き取れます', zh: '听得清楚', tw: '聽得清楚');
  }
  if (score == 3) {
    return tr('발음이 조금 흐려요', 'A bit unclear', ja: '少し不明瞭', zh: '有点不清楚', tw: '有點不清楚');
  }
  return tr('알아듣기 어려워요', 'Hard to understand', ja: '聞き取りにくい', zh: '很难听清', tw: '很難聽清');
}

class PronThumbs extends StatelessWidget {
  final int score;
  final double size;
  final bool showLabel;
  const PronThumbs(this.score, {super.key, this.size = 13, this.showLabel = true});

  @override
  Widget build(BuildContext context) {
    final good = pronGood(score);
    final color = good ? AppColors.teal : AppColors.coral;
    final icon = good ? Icons.thumb_up_rounded : Icons.thumb_down_rounded;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var k = 0; k < pronThumbCount(score); k++)
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Icon(icon, size: size, color: color),
          ),
        if (showLabel) ...[
          const SizedBox(width: 3),
          Text(pronLabel(score), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ],
    );
  }
}
