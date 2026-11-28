import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../models/models.dart';
import '../../services/flashcard_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/ui_kit.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../flashcards/flashcard_screen.dart';
import '../profile/report_screen.dart';

/// 첫 번째 탭 — 학습 홈(2026-11-27). 예전의 넘기는 카드 덱(AI 매칭) 자리.
/// 코치 수업 · 복습 · 리포트 · AI 대화 연습 상대를 목록으로 고른다. 넘기기·매칭·하루 한도는 없다.
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  bool _allCoaches = false;
  int _partners = 8;

  @override
  void initState() {
    super.initState();
    appState.addListener(_changed);
    flashcards.addListener(_changed);
  }

  @override
  void dispose() {
    appState.removeListener(_changed);
    flashcards.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// 내 수준 튜터 → 내 목표에 맞는 코치 → 나머지 순서.
  List<Bot> _coaches() {
    final pool = BotRepository.all.where((b) => b.isCoach && b.lang == appState.targetLang).toList();
    int rank(Bot b) {
      if (b.level.isNotEmpty) return b.level == appState.level ? 0 : 3;
      if (b.goal.isNotEmpty && appState.goals.contains(b.goal)) return 1;
      return 2;
    }

    final order = {for (var i = 0; i < pool.length; i++) pool[i].id: i};
    pool.sort((a, b) => rank(a) != rank(b) ? rank(a).compareTo(rank(b)) : order[a.id]!.compareTo(order[b.id]!));
    return pool;
  }

  /// 대화 연습 상대(AI 친구) — 날마다 다른 순서.
  List<Bot> _friends() {
    final now = DateTime.now();
    final list = BotRepository.all.where((b) => !b.isCoach && b.lang == appState.targetLang).toList()
      ..shuffle(Random(now.year * 1000 + now.month * 50 + now.day));
    return list;
  }

  void _open(Bot bot) {
    appState.addMatchedBot(bot.id); // 대화 탭 목록에 방이 남는다
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => botChatRoom(bot)));
  }

  Future<void> _preview(Bot bot) async {
    final go = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              _avatar(bot, 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(bot.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Tag(text: bot.subtitle, color: AppColors.teal),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            if (bot.isCoach && bot.intro.isNotEmpty)
              Text(bot.intro, style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.ink))
            else if (!bot.isCoach)
              Text([bot.job, ...bot.hobbies].where((s) => s.isNotEmpty).join(' · '),
                  style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.ink)),
            const SizedBox(height: 10),
            Text('"${bot.opener}"', style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.inkSoft)),
            const SizedBox(height: 10),
            const Text('AI 가 대화 상대가 되어 줘요. 실제 사람이 아니에요.', style: TextStyle(fontSize: 12, color: AppColors.inkFaint)),
            const SizedBox(height: 16),
            GradientButton(label: bot.isCoach ? '수업 시작' : '대화 연습 시작', onTap: () => Navigator.pop(ctx, true)),
          ]),
        ),
      ),
    );
    if (go == true && mounted) _open(bot);
  }

  Widget _avatar(Bot bot, double size) => BotAvatar(botId: bot.id, size: size, radius: size * 0.3);

  @override
  Widget build(BuildContext context) {
    final coaches = _coaches();
    final friends = _friends();
    final shownCoaches = _allCoaches ? coaches : coaches.take(5).toList();
    final due = flashcards.due.length;
    final lang = Language.byCode(appState.targetLang);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Row(children: [
            const BrandMark(size: 26),
            const Spacer(),
            LangFlag(lang: appState.targetLang, size: 20),
            const SizedBox(width: 6),
            Text(lang.native, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(width: 8),
            Tag(text: appState.level, color: AppColors.teal),
          ]),
          const SizedBox(height: 18),
          Text('오늘의 학습', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: _tile(Icons.style_rounded, AppColors.teal, '복습', due > 0 ? '오늘 $due장' : '오늘 복습 끝',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FlashcardScreen())).then((_) => _changed())),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _tile(Icons.bar_chart_rounded, AppColors.coral, '학습 리포트', '교정 · 약점 · 다음 연습',
                  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportScreen()))),
            ),
          ]),
          const SizedBox(height: 26),
          _header('코치와 수업', '문제를 풀고 바로 교정받아요'),
          if (coaches.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('이 언어는 아직 코치가 없어요. 아래 대화 연습으로 시작해 보세요.', style: TextStyle(fontSize: 13.5, color: AppColors.inkSoft)),
            ),
          for (final b in shownCoaches) _row(b),
          if (coaches.length > 5 && !_allCoaches)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _allCoaches = true),
                child: Text('코치 ${coaches.length}명 모두 보기', style: const TextStyle(color: AppColors.tealDeep, fontWeight: FontWeight.w700)),
              ),
            ),
          const SizedBox(height: 22),
          _header('대화 연습', 'AI 상대와 실제 대화처럼 말해 봐요'),
          for (final b in friends.take(_partners)) _row(b),
          if (friends.length > _partners)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _partners += 12),
                child: const Text('더 보기', style: TextStyle(color: AppColors.tealDeep, fontWeight: FontWeight.w700)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _header(String title, String sub) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        ]),
      );

  Widget _tile(IconData icon, Color color, String title, String sub, VoidCallback onTap) => Tappable(
        scale: 0.98,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.line), boxShadow: AppColors.softShadow),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 2),
            Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
          ]),
        ),
      );

  Widget _row(Bot b) {
    final started = appState.matchedBots.contains(b.id);
    final sub = b.isCoach ? b.intro : [b.mbti, b.job, ...b.hobbies.take(1)].where((s) => s.isNotEmpty).join(' · ');
    return Tappable(
      scale: 0.99,
      onTap: () => started ? _open(b) : _preview(b),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          _avatar(b, 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(b.isCoach ? '${b.name} · ${b.job}' : '${b.name} · ${b.countryKo} ${b.city}',
                      overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
                const SizedBox(width: 6),
                const Tag(text: 'AI', color: AppColors.inkFaint),
              ]),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
              ],
            ]),
          ),
          if (started) const Tag(text: '이어 하기', color: AppColors.teal),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ]),
      ),
    );
  }
}
