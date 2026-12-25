import '../../l10n/pron_strings.dart';
import '../pron/pron_screen.dart';
import '../diary/diary_screen.dart';
import '../../l10n/study_strings.dart';
import '../../widgets/prep_card.dart';
import 'lang_sheet.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../data/persona_tags.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/account_service.dart';
import '../../services/flashcard_service.dart';
import '../../state/app_state.dart';
import '../../widgets/two_pane.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/ui_kit.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../flashcards/flashcard_screen.dart';
import '../profile/report_screen.dart';
import '../search/bot_search_screen.dart';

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
    openScreen(context, (_) => botChatRoom(bot));
  }

  Future<void> _preview(Bot bot) async {
    final go = await showBotPreview(context, bot);
    if (go && mounted) _open(bot);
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
            // 누르면 배우는 언어를 바꾸거나 더한다(여러 언어를 함께 배울 수 있다).
            Tappable(
              key: const Key('learn_lang'),
              onTap: () => showLangSheet(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 7, 6, 7),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  LangFlag(lang: appState.targetLang, size: 20),
                  const SizedBox(width: 6),
                  Text(lang.native, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(width: 8),
                  Tag(text: appState.level, color: AppColors.teal),
                  if (appState.targetLangs.length > 1) ...[
                    const SizedBox(width: 6),
                    Text('+${appState.targetLangs.length - 1}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.coral)),
                  ],
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: AppColors.inkSoft),
                ]),
              ),
            ),
          ]),
          if (account.peopleEnabled) ...[
            const SizedBox(height: 14),
            // 언어 교환이 먼저, AI 는 그 사이의 연습(문구 기획안 COPY_EXCHANGE.md ⑥).
            Text(tr('AI 연습', 'AI practice', ja: 'AI練習', zh: 'AI 练习', tw: 'AI 練習'), style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(tr('언어 친구의 답을 기다리는 동안 AI와 연습해요.', 'Practice with AI while you wait for your partners to reply.',
                ja: '友達の返事を待つあいだ、AIと練習しましょう。', zh: '等语伴回复的时候，先和 AI 练一练。', tw: '等語伴回覆的時候，先和 AI 練一練。'),
                style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft, fontWeight: FontWeight.w500)),
          ],
          const SizedBox(height: 16),
          BotSearchEntry(key: const Key('learn_search'), tags: true, onClosed: _changed),
          const SizedBox(height: 22),
          Text(tr('복습과 리포트', 'Review & report', ja: '復習とレポート', zh: '复习与报告', tw: '複習與報告'), style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: _tile(Icons.style_rounded, AppColors.teal, tr('복습', 'Review', ja: '復習', zh: '复习', tw: '複習'), due > 0 ? tr('오늘 $due장', due == 1 ? '1 card today' : '$due cards today',
                  ja: '今日 $due枚',
                  zh: '今天 $due 张',
                  tw: '今天 $due 張') : tr('오늘 복습 끝', 'All done today',
                  ja: '今日の復習完了',
                  zh: '今日复习完成',
                  tw: '今日複習完成'),
                  () => openScreen(context, (_) => const FlashcardScreen()).then((_) => _changed())),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _tile(Icons.bar_chart_rounded, AppColors.coral, tr('학습 리포트', 'Learning report', ja: '学習レポート', zh: '学习报告', tw: '學習報告'), tr('교정 · 약점 · 다음 연습', 'Fixes · weak spots · next steps',
                  ja: '添削 · 弱点 · 次の練習',
                  zh: '纠错 · 弱点 · 下一步练习',
                  tw: '糾錯 · 弱點 · 下一步練習'),
                  () => openScreen(context, (_) => const ReportScreen())),
            ),
          ]),
          const SizedBox(height: 12),
          KeyedSubtree(
            key: const Key('learn_pron'),
            child: _tile(Icons.record_voice_over_rounded, AppColors.coral, pl('title'), pl('tile_sub'),
                () => openScreen(context, (_) => const PronScreen())),
          ),
          const SizedBox(height: 12),
          KeyedSubtree(
            key: const Key('learn_diary'),
            child: _tile(Icons.edit_note_rounded, AppColors.teal, sl('diary_title'), sl('diary_sub'),
                () => openScreen(context, (_) => const DiaryScreen())),
          ),
          const SizedBox(height: 26),
          _header(tr('AI 코치와 수업', 'Lessons with an AI coach', ja: 'AIコーチとレッスン', zh: '跟 AI 教练上课', tw: '跟 AI 教練上課'), tr('문제를 풀고 바로 교정받아요', 'Answer questions and get corrected right away',
              ja: '問題を解いて、すぐに添削してもらえます',
              zh: '做题并立即获得纠正',
              tw: '做題並立即獲得糾正')),
          if (coaches.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(tr('이 언어는 아직 코치가 없어요. 아래 대화 연습으로 시작해 보세요.', 'No coaches for this language yet. Start with a chat below.',
                  ja: 'この言語にはまだコーチがいません。下の会話練習から始めてみましょう。',
                  zh: '这种语言还没有教练。先从下面的对话练习开始吧。',
                  tw: '這個語言還沒有教練。先從下面的對話練習開始吧。'),
                  style: const TextStyle(fontSize: 13.5, color: AppColors.inkSoft)),
            ),
          for (final b in shownCoaches) _row(b),
          if (coaches.length > 5 && !_allCoaches)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _allCoaches = true),
                child: Text(tr('코치 ${coaches.length}명 모두 보기', 'See all ${coaches.length} coaches',
                    ja: 'コーチ${coaches.length}人をすべて見る',
                    zh: '查看全部 ${coaches.length} 位教练',
                    tw: '查看全部 ${coaches.length} 位教練', /*L10N*/ x: {'ar': 'عرض كل المدرّبين (${coaches.length})', 'de': 'Alle ${coaches.length} Coaches ansehen', 'el': 'Δες και τους ${coaches.length} coaches', 'es': 'Ver los ${coaches.length} coaches', 'fa': 'دیدن هر ${coaches.length} مربی', 'fil': 'Tingnan ang lahat ng ${coaches.length} coach', 'fr': 'Voir les ${coaches.length} coachs', 'hi': 'सभी ${coaches.length} कोच देखें', 'hu': 'Összes tanár (${coaches.length})', 'id': 'Lihat semua ${coaches.length} pelatih', 'it': 'Vedi tutti i ${coaches.length} coach', 'kk': 'Барлық ${coaches.length} коучты көру', 'km': 'មើលគ្រូបង្វឹកទាំង ${coaches.length} នាក់', 'lo': 'ເບິ່ງໂຄ້ຊທັງໝົດ ${coaches.length} ຄົນ', 'mn': 'Бүх ${coaches.length} дасгалжуулагчийг харах', 'ms': 'Lihat kesemua ${coaches.length} jurulatih', 'my': 'နည်းပြ ${coaches.length} ဦးလုံး ကြည့်ရန်', 'nl': 'Alle ${coaches.length} coaches bekijken', 'pl': 'Zobacz wszystkich trenerów (${coaches.length})', 'pt': 'Ver todos os ${coaches.length} coaches', 'ru': 'Все коучи (${coaches.length})', 'th': 'ดูโค้ชทั้งหมด ${coaches.length} คน', 'tr': '${coaches.length} koçun tümünü gör', 'uz': 'Barcha ${coaches.length} ta murabbiyni koʻrish', 'vi': 'Xem tất cả ${coaches.length} huấn luyện viên'} /*END*/), style: const TextStyle(color: AppColors.tealDeep, fontWeight: FontWeight.w700)),
              ),
            ),
          const SizedBox(height: 22),
          _header(tr('AI와 대화 연습', 'Chat practice with AI', ja: 'AIと会話練習', zh: '和 AI 练对话', tw: '和 AI 練對話'), tr('친구와 말하기 전에 부담 없이 연습해요', 'Warm up before you talk with your partners',
              ja: '友達と話す前に、気軽に練習しましょう',
              zh: '和朋友聊天之前，先轻松练一练',
              tw: '和朋友聊天之前，先輕鬆練一練')),
          for (final b in friends.take(_partners)) _row(b),
          if (friends.length > _partners)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _partners += 12),
                child: Text(tr('더 보기', 'Show more', ja: 'もっと見る', zh: '查看更多', tw: '查看更多'), style: const TextStyle(color: AppColors.tealDeep, fontWeight: FontWeight.w700)),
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
    final sub = b.isCoach ? b.intro : [b.mbti, b.job, ...PersonaTags.labelsOf(b).take(2).map((t) => '#$t')].where((s) => s.isNotEmpty).join(' · ');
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
                  child: Text(b.isCoach ? '${b.name} · ${b.job}' : '${b.name} · ${b.place}',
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
          if (started) Tag(text: tr('이어 하기', 'Continue', ja: '続きから', zh: '继续', tw: '繼續'), color: AppColors.teal),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ]),
      ),
    );
  }
}

/// AI 친구·코치 미리 보기 시트 — 학습 탭과 검색 화면이 같이 쓴다. 시작을 누르면 true.
Future<bool> showBotPreview(BuildContext context, Bot bot) async {
  final go = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // 준비 카드가 붙으면 기본 높이를 넘을 수 있다
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              BotAvatar(botId: bot.id, size: 54, radius: 16),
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
            if (!bot.isCoach && PersonaTags.of(bot.id).isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in PersonaTags.labelsOf(bot)) Tag(text: '#$t', color: AppColors.coral),
              ]),
            ],
            const SizedBox(height: 10),
            Text('"${bot.opener}"', textDirection: const {'ar-eg', 'ar-sa', 'fa', 'he', 'ur'}.contains(bot.lang) ? TextDirection.rtl : TextDirection.ltr, style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.inkSoft)),
            if (!bot.isCoach) PrepCard(botId: bot.id, lang: bot.lang, level: appState.level),
            const SizedBox(height: 10),
            Text(tr('AI 가 대화 상대가 되어 줘요. 실제 사람이 아니에요.', 'You\'ll be chatting with an AI, not a real person.',
                ja: '会話の相手はAIです。実在の人ではありません。',
                zh: '和你聊天的是 AI，不是真人。',
                tw: '和你聊天的是 AI，不是真人。'), style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
            const SizedBox(height: 16),
            GradientButton(label: bot.isCoach ? tr('수업 시작', 'Start lesson', ja: 'レッスン開始', zh: '开始上课', tw: '開始上課') : tr('대화 연습 시작', 'Start chatting',
                ja: '会話練習を始める',
                zh: '开始对话练习',
                tw: '開始對話練習'), onTap: () => Navigator.pop(ctx, true)),
          ]),
        ),
      ),
    );
  return go == true;
}
