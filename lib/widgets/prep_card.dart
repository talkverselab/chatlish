import 'package:flutter/material.dart';

import '../l10n/study_strings.dart';
import '../services/study_api.dart';
import '../theme/app_colors.dart';

/// 대화 전 준비 카드(2026-12-25): AI 친구의 관심사에 맞는 단원에서 고른 "오늘 써 볼 표현".
/// 서버가 맞는 단원을 못 찾거나 응답이 늦으면 아무것도 그리지 않는다(자리도 차지하지 않는다).
class PrepCard extends StatefulWidget {
  const PrepCard({super.key, required this.botId, required this.lang, required this.level});
  final String botId, lang, level;

  @override
  State<PrepCard> createState() => _PrepCardState();
}

class _PrepCardState extends State<PrepCard> {
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    StudyApi.prep(widget.botId, widget.lang, widget.level).then((d) {
      if (mounted && d != null) setState(() => _d = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) return const SizedBox.shrink();
    final say = [for (final s in (d['say'] as List? ?? const [])) '$s'].take(2).toList();
    final rtl = const {'ar-eg', 'ar-sa', 'fa', 'he', 'ur'}.contains(widget.lang);
    return Container(
      key: const ValueKey('prep_card'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.lightbulb_outline_rounded, size: 16, color: AppColors.tealDeep),
          const SizedBox(width: 6),
          Text(sl('prep_title'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
        ]),
        const SizedBox(height: 6),
        Text('${d['pt']}', textDirection: TextDirection.ltr, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.ink)),
        if (say.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(sl('prep_try'), style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
          const SizedBox(height: 4),
          for (final s in say)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Directionality(
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                child: SizedBox(
                  width: double.infinity,
                  child: SelectableText(s, style: const TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink)),
                ),
              ),
            ),
        ] else if ('${d['tip'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('${d['tip']}', textDirection: TextDirection.ltr, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.inkSoft)),
        ],
      ]),
    );
  }
}
