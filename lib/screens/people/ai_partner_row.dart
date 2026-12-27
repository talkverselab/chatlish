import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../data/persona_tags.dart';
import '../../models/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/two_pane.dart';
import '../../widgets/ui_kit.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import 'exchange_strings.dart';

/// 작은 "AI" 딱지 — AI 는 어디서나 AI 로 읽히게(색 하나에 기대지 않고 글자로).
class AiMark extends StatelessWidget {
  const AiMark({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: AppColors.indigo, borderRadius: BorderRadius.circular(6)),
        child: const Text('AI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.4)),
      );
}

/// 찾기 목록 아래 "AI 연습 상대" 한 줄. 사람 줄과 헷갈리지 않게: 이름 뒤에 항상 "· AI", 위치는 "AI · <도시> 설정",
/// 활동 중 점·나이대·성별은 붙이지 않고, 단추는 "인사하기"가 아니라 "바로 대화"(바로 열린다).
class AiPartnerRow extends StatelessWidget {
  const AiPartnerRow({super.key, required this.bot});
  final Bot bot;

  @override
  Widget build(BuildContext context) {
    final tags = PersonaTags.labelsOf(bot).take(3).map((t) => '#$t').join('  ');
    void open() => openScreen(context, (_) => botChatRoom(bot));
    return Tappable(
      scale: 0.99,
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.indigo.withValues(alpha: 0.55), width: 1.5)),
            child: BotAvatar(botId: bot.id, size: 50),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${bot.name} · AI',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 3),
              Row(children: [
                LangFlag(lang: bot.lang, size: 14, ring: false),
                const SizedBox(width: 4),
                Flexible(
                  child: Text('${Language.byCode(bot.lang).native} · ${EX.aiSetIn(bot.city)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                ),
              ]),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(tags, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.indigo)),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          Tappable(
            onTap: open,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.indigo)),
              child: Text(EX.aiChatNow, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.indigo)),
            ),
          ),
        ]),
      ),
    );
  }
}
