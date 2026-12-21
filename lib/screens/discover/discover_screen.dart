import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../l10n/tr.dart';
import '../../state/app_state.dart';
import '../chat/chat_room.dart';
import '../../models/models.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'profile_sheet.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> with TickerProviderStateMixin {
  late List<MatchProfile> _deck;
  int _top = 0;

  @override
  void initState() {
    super.initState();
    _deck = _freshDeck();
    appState.addListener(_onAppState);
  }

  String _deckLang = appState.targetLang;

  /// 콜드스타트 덱 = AI 봇(카드에 AI 표시). 사용자가 고르는 게 아니라 순서대로 만난다.
  List<MatchProfile> _freshDeck() => BotRepository.deck().map((b) => b.toProfile()).toList();

  void _onAppState() {
    if (!mounted || appState.targetLang == _deckLang) return;
    _deckLang = appState.targetLang; // 학습 언어가 바뀌면 그 언어 봇으로 다시
    setState(() {
      _deck = _freshDeck();
      _top = 0;
    });
  }

  @override
  void dispose() {
    appState.removeListener(_onAppState);
    super.dispose();
  }

  void _advance() {
    setState(() => _top++);
    if (_top >= _deck.length - 1) {
      // 끝까지 넘겼으면 아직 매칭 안 된 봇으로 다시 채운다.
      final more = _freshDeck();
      if (more.isNotEmpty) setState(() => _deck = [..._deck, ...more]);
    }
  }

  /// AI 봇은 호감을 보내면 바로 매칭 — 방이 채팅 목록에 생기고 봇이 먼저 인사한다.
  Future<void> _matched(MatchProfile p) async {
    final bot = BotRepository.byId(p.botId);
    if (bot == null) return;
    appState.addMatchedBot(bot.id);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(tr('${bot.name}님과 매칭됐어요 🎉', 'You matched with ${bot.name} 🎉',
            ja: '${bot.name}さんとマッチしました 🎉',
            zh: '你和 ${bot.name} 配对成功 🎉',
            tw: '你和 ${bot.name} 配對成功 🎉', /*L10N*/ x: {'ar': 'تطابقتَ مع ${bot.name} 🎉', 'de': 'Match mit ${bot.name} 🎉', 'el': 'Ταίριαξες με: ${bot.name} 🎉', 'es': 'Hiciste match con ${bot.name} 🎉', 'fa': 'با ${bot.name} جور شدید 🎉', 'fil': 'Nag-match kayo ni ${bot.name} 🎉', 'fr': 'Tu as un match avec ${bot.name} 🎉', 'hi': 'आप ${bot.name} से मैच हो गए 🎉', 'hu': 'Párba kerültetek: ${bot.name} 🎉', 'id': 'Kamu cocok dengan ${bot.name} 🎉', 'it': 'Match con ${bot.name} 🎉', 'kk': 'Жаңа сұхбаттасыңыз — ${bot.name} 🎉', 'km': 'អ្នកបានផ្គូផ្គងជាមួយ ${bot.name} 🎉', 'lo': 'ເຈົ້າຈັບຄູ່ກັບ ${bot.name} ແລ້ວ 🎉', 'mn': 'Шинэ найзтай таарлаа: ${bot.name} 🎉', 'ms': 'Anda dipadankan dengan ${bot.name} 🎉', 'my': '${bot.name} နဲ့ တွဲဖက်မိပါပြီ 🎉', 'nl': 'Je hebt een match met ${bot.name} 🎉', 'pl': 'Masz dopasowanie: ${bot.name} 🎉', 'pt': 'Você deu match com ${bot.name} 🎉', 'ru': 'У тебя новый собеседник: ${bot.name} 🎉', 'th': 'คุณจับคู่กับ ${bot.name} แล้ว 🎉', 'tr': '${bot.name} ile eşleştin 🎉', 'uz': '${bot.name} bilan tanishdingiz 🎉', 'vi': 'Bạn đã ghép đôi với ${bot.name} 🎉'} /*END*/),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tag(text: bot.subtitle, color: AppColors.teal),
            const SizedBox(height: 10),
            Text('"${bot.opener}"', style: const TextStyle(fontSize: 14, height: 1.4)),
            const SizedBox(height: 10),
            Text(tr('AI가 대화 상대가 되어 줘요. 실제 사람이 아니에요.', 'You\'ll be chatting with an AI, not a real person.',
                ja: '会話の相手はAIです。実在の人ではありません。',
                zh: '和你聊天的是 AI，不是真人。',
                tw: '和你聊天的是 AI，不是真人。'),
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('계속 둘러보기', 'Keep browsing',
              ja: '引き続き見る',
              zh: '继续浏览',
              tw: '繼續瀏覽'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('대화 시작', 'Start chatting', ja: '会話を始める', zh: '开始聊天', tw: '開始聊天')),
          ),
        ],
      ),
    );
    if (go == true && mounted) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => botChatRoom(bot)));
    }
  }

  /// 호감 계열 액션 — 무료 1일 3명 한도(메모 09 Trigger 1)에 걸리면
  /// 넘어가지 않고 업그레이드 시트를 연다. 패스(X)는 무제한.
  void _like() {
    if (_top >= _deck.length) return;
    if (!progress.tryMatch()) {
      showUpgradeSheet(context,
          trigger: tr('오늘의 무료 매칭 3명을 모두 만났어요 — Basic부터 매칭 무제한이에요',
              'You\'ve met all 3 free matches for today — matching is unlimited from Basic',
              ja: '今日の無料マッチ3人すべてに会いました — Basicからマッチ無制限です',
              zh: '今天的 3 个免费配对已用完 — Basic 起配对无限制',
              tw: '今天的 3 個免費配對已用完 — Basic 起配對無限制'));
      return;
    }
    final p = _deck[_top];
    _advance();
    _matched(p);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) => Column(
          children: [
            _topBar(context),
            _filterRow(),
            const SizedBox(height: 6),
            Expanded(child: _cardArea()),
            _actionBar(),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 14, 4),
      child: Row(
        children: [
          const BrandMark(size: 26),
          const Spacer(),
          if (progress.matchesLeft >= 0) _matchQuota(),
          _circleIcon(Icons.tune_rounded, () {}),
          const SizedBox(width: 8),
          _circleIcon(Icons.bolt_rounded, () {}, accent: true),
        ],
      ),
    );
  }

  /// 무료 티어의 오늘 남은 매칭 카운터 — 한도가 보여야 트리거가 작동한다.
  Widget _matchQuota() {
    final left = progress.matchesLeft;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tappable(
        onTap: () => showUpgradeSheet(context,
            trigger: tr('무료 매칭은 하루 3명 — Basic부터 무제한이에요', 'Free matching is 3 a day — unlimited from Basic',
                ja: '無料マッチは1日3人 — Basicから無制限です',
                zh: '免费配对每天 3 人 — Basic 起无限制',
                tw: '免費配對每天 3 人 — Basic 起無限制')),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: left == 0 ? AppColors.coralSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: left == 0 ? AppColors.coral : AppColors.line),
          ),
          child: Row(
            children: [
              Icon(Icons.favorite_rounded,
                  size: 13, color: left == 0 ? AppColors.coral : AppColors.inkSoft),
              const SizedBox(width: 4),
              Text('$left/${ProgressState.freeDailyMatches}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: left == 0 ? AppColors.coral : AppColors.inkSoft)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleIcon(IconData icon, VoidCallback onTap, {bool accent = false}) {
    return Tappable(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: accent ? AppColors.coralSoft : AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.line),
        ),
        child: Icon(icon, size: 19, color: accent ? AppColors.coral : AppColors.ink),
      ),
    );
  }

  Widget _filterRow() {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _CaretPill(label: tr('학습 언어', 'Language', ja: '学習言語', zh: '学习语言', tw: '學習語言')),
          const SizedBox(width: 8),
          _CaretPill(label: tr('레벨', 'Level', ja: 'レベル', zh: '水平', tw: '程度')),
          const SizedBox(width: 8),
          _CaretPill(label: tr('나이', 'Age', ja: '年齢', zh: '年龄', tw: '年齡')),
          const SizedBox(width: 8),
          _CaretPill(label: tr('활동', 'Activity', ja: '活動状況', zh: '活跃度', tw: '活躍度')),
        ],
      ),
    );
  }

  Widget _cardArea() {
    return LayoutBuilder(
      builder: (context, c) {
        final cards = <Widget>[];
        // Render up to 2 cards: the back peeking card and the draggable top.
        for (var depth = math.min(1, _deck.length - _top - 1); depth >= 0; depth--) {
          final i = _top + depth;
          if (i >= _deck.length) continue;
          final profile = _deck[i];
          if (depth == 0) {
            cards.add(_DraggableCard(
              key: ValueKey('card_$i'),
              profile: profile,
              onDismissed: _advance,
              onLiked: _like, // 오른쪽으로 넘기면 호감
              onTapDetails: () => showProfileSheet(context, profile),
            ));
          } else {
            cards.add(Positioned.fill(
              child: Transform.scale(
                scale: 0.94,
                child: Transform.translate(
                  offset: const Offset(0, 14),
                  child: Opacity(
                    opacity: 0.6,
                    child: _ProfileCardVisual(profile: profile, dragX: 0),
                  ),
                ),
              ),
            ));
          }
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
          child: Stack(children: cards),
        );
      },
    );
  }

  Widget _actionBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionButton(
            icon: Icons.close_rounded,
            color: AppColors.inkSoft,
            size: 58,
            onTap: _advance,
          ),
          _ActionButton(
            icon: Icons.star_rounded,
            color: AppColors.indigo,
            size: 48,
            onTap: _like,
          ),
          _ActionButton(
            icon: Icons.waving_hand_rounded,
            gradient: AppColors.brandSunset,
            size: 64,
            onTap: _like,
          ),
          _ActionButton(
            icon: Icons.chat_bubble_rounded,
            color: AppColors.teal,
            size: 48,
            onTap: _like,
          ),
        ],
      ),
    );
  }
}

/// Hinge-style filter pill with a dropdown caret ("학습 언어 ▾").
class _CaretPill extends StatelessWidget {
  const _CaretPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      scale: 0.95,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppColors.line, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
            const SizedBox(width: 3),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 17, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    this.color,
    this.gradient,
    required this.size,
    this.onTap,
  });
  final IconData icon;
  final Color? color;
  final List<Color>? gradient;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: gradient == null ? AppColors.surface : null,
          gradient: gradient == null ? null : LinearGradient(colors: gradient!),
          shape: BoxShape.circle,
          border: gradient == null ? Border.all(color: AppColors.line, width: 1.4) : null,
          boxShadow: [
            BoxShadow(
              color: (gradient?.last ?? AppColors.ink).withValues(alpha: gradient == null ? 0.06 : 0.34),
              blurRadius: gradient == null ? 14 : 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(icon, color: gradient == null ? color : Colors.white, size: size * 0.42),
      ),
    );
  }
}

/// The top, draggable Hinge-style card.
class _DraggableCard extends StatefulWidget {
  const _DraggableCard({
    super.key,
    required this.profile,
    required this.onDismissed,
    required this.onLiked,
    required this.onTapDetails,
  });
  final MatchProfile profile;
  final VoidCallback onLiked;
  final VoidCallback onDismissed;
  final VoidCallback onTapDetails;

  @override
  State<_DraggableCard> createState() => _DraggableCardState();
}

class _DraggableCardState extends State<_DraggableCard> with SingleTickerProviderStateMixin {
  Offset _drag = Offset.zero;
  Size _size = Size.zero;
  late AnimationController _return;
  Animation<Offset>? _returnAnim;

  @override
  void initState() {
    super.initState();
    _return = AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
      ..addListener(() {
        if (_returnAnim != null) setState(() => _drag = _returnAnim!.value);
      });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    setState(() => _drag += d.delta);
  }

  void _onPanEnd(DragEndDetails d) {
    final threshold = (_size.width == 0 ? 320 : _size.width) * 0.32;
    if (_drag.dx.abs() > threshold) {
      _flyOut(_drag.dx > 0 ? 1 : -1);
    } else {
      _animateBack();
    }
  }

  void _flyOut(int dir) {
    final end = Offset(dir * (_size.width + 200), _drag.dy + 40);
    _returnAnim = Tween(begin: _drag, end: end)
        .animate(CurvedAnimation(parent: _return, curve: Curves.easeOutCubic));
    _return.forward(from: 0).whenComplete(() {
      dir > 0 ? widget.onLiked() : widget.onDismissed();
    });
  }

  void _animateBack() {
    _returnAnim = Tween(begin: _drag, end: Offset.zero)
        .animate(CurvedAnimation(parent: _return, curve: Curves.easeOutBack));
    _return.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      _size = Size(c.maxWidth, c.maxHeight);
      final angle = (_drag.dx / (c.maxWidth == 0 ? 1 : c.maxWidth)) * 0.18;
      return Transform.translate(
        offset: _drag,
        child: Transform.rotate(
          angle: angle,
          child: GestureDetector(
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            onTap: widget.onTapDetails,
            child: _ProfileCardVisual(profile: widget.profile, dragX: _drag.dx),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _return.dispose();
    super.dispose();
  }
}

/// The visual content of a discover card (no gesture logic).
class _ProfileCardVisual extends StatelessWidget {
  const _ProfileCardVisual({required this.profile, required this.dragX});
  final MatchProfile profile;
  final double dragX;

  @override
  Widget build(BuildContext context) {
    final like = (dragX / 120).clamp(0.0, 1.0);
    final pass = (-dragX / 120).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          SmartImage(url: profile.photos.first, seed: profile.name),
          // Bottom legibility gradient.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC0E0F14), Color(0xF20A0B0F)],
                stops: [0.4, 0.82, 1],
              ),
            ),
          ),
          // Online + distance chips (top).
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Row(
              children: [
                if (profile.botId != null)
                  _glassChip('AI', Colors.white)
                else if (profile.online)
                  _glassChip(tr('● 온라인', '● Online', ja: '● オンライン', zh: '● 在线', tw: '● 線上'), AppColors.online),
                const Spacer(),
                _glassChip(
                    profile.botId != null
                        ? '${profile.country} · ${profile.city}'
                        : '${_dist(profile.distanceKm)} · ${profile.city}',
                    Colors.white),
              ],
            ),
          ),
          // Info block (bottom).
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        '${profile.name}, ${profile.age}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    if (profile.verified) ...[
                      const SizedBox(width: 7),
                      const Icon(Icons.verified_rounded, color: Color(0xFF4FC3F7), size: 19),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                _langRibbon(),
                const SizedBox(height: 10),
                Text(
                  profile.bio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final it in profile.interests.take(3)) _interestChip(it),
                  ],
                ),
              ],
            ),
          ),
          // LIKE / PASS stamps.
          Positioned(
            top: 60,
            left: 22,
            child: _stamp(tr('인사하기', 'Say hi', ja: 'あいさつ', zh: '打招呼', tw: '打招呼'), AppColors.coral, like, -0.2),
          ),
          Positioned(
            top: 60,
            right: 22,
            child: _stamp(tr('다음에', 'Later', ja: 'また今度', zh: '下次', tw: '下次'), AppColors.inkSoft, pass, 0.2),
          ),
        ],
      ),
    );
  }

  Widget _langRibbon() {
    Widget pair(String label, List<String> langs, Color tint) {
      return Container(
        padding: const EdgeInsets.fromLTRB(8, 5, 11, 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < langs.length; i++)
              Align(
                widthFactor: i == 0 ? 1 : 0.66,
                child: LangFlag(lang: langs[i], size: 18),
              ),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }

    return Row(
      children: [
        pair(tr('모국어', 'Native', ja: '母語', zh: '母语', tw: '母語'), [profile.nativeLang], AppColors.teal),
        const SizedBox(width: 8),
        Icon(Icons.swap_horiz_rounded, color: Colors.white.withValues(alpha: 0.7), size: 18),
        const SizedBox(width: 8),
        pair(tr('학습 · ${profile.level}', 'Learning · ${profile.level}',
            ja: '学習 · ${profile.level}',
            zh: '学习 · ${profile.level}',
            tw: '學習 · ${profile.level}', /*L10N*/ x: {'ar': 'يتعلّم · ${profile.level}', 'de': 'Lernt · ${profile.level}', 'el': 'Μαθαίνει · ${profile.level}', 'es': 'Aprendiendo · ${profile.level}', 'fa': 'در حال یادگیری · ${profile.level}', 'fil': 'Inaaral · ${profile.level}', 'fr': 'Apprend · ${profile.level}', 'hi': 'सीख रहे हैं · ${profile.level}', 'hu': 'Tanul · ${profile.level}', 'id': 'Belajar · ${profile.level}', 'it': 'Studia · ${profile.level}', 'kk': 'Үйренуде · ${profile.level}', 'km': 'កំពុងរៀន · ${profile.level}', 'lo': 'ກຳລັງຮຽນ · ${profile.level}', 'mn': 'Сурч байна · ${profile.level}', 'ms': 'Belajar · ${profile.level}', 'my': 'သင်ယူနေ · ${profile.level}', 'nl': 'Niveau · ${profile.level}', 'pl': 'Uczy się · ${profile.level}', 'pt': 'Aprendendo · ${profile.level}', 'ru': 'Учит · ${profile.level}', 'th': 'กำลังเรียน · ${profile.level}', 'tr': 'Öğreniyor · ${profile.level}', 'uz': 'Oʻrganmoqda · ${profile.level}', 'vi': 'Đang học · ${profile.level}'} /*END*/), profile.learning, AppColors.coral),
      ],
    );
  }

  Widget _interestChip(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(t,
            style: const TextStyle(
                color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
      );

  Widget _glassChip(String t, Color dot) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x55000000),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(t,
            style: TextStyle(
                color: dot == Colors.white ? Colors.white : dot,
                fontSize: 11,
                fontWeight: FontWeight.w700)),
      );

  Widget _stamp(String text, Color color, double opacity, double angle) {
    return Opacity(
      opacity: opacity,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 3),
            borderRadius: BorderRadius.circular(12),
            color: color.withValues(alpha: 0.12),
          ),
          child: Text(text,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 1)),
        ),
      ),
    );
  }

  String _dist(double km) {
    if (km < 100) return '${km.toStringAsFixed(0)}km';
    return '${(km / 1000).toStringAsFixed(1)}k km';
  }
}

/// 매칭된 AI 봇의 대화방 — 매칭 화면·채팅 목록이 같이 쓴다.
ChatRoom botChatRoom(Bot bot) => ChatRoom(
      title: '${bot.name} · ${bot.subtitle}',
      photoSeed: bot.id,
      isPersona: true,
      partnerNative: bot.lang,
      myTarget: bot.lang,
      online: true,
      bot: bot,
    );
