import 'package:flutter/material.dart';

import '../../l10n/tr.dart';

import '../../services/account_service.dart';

import '../../widgets/two_pane.dart';
import '../../theme/app_colors.dart';
import '../people/people_screen.dart';
import '../../services/people_service.dart';
import '../../services/push_service.dart';
import '../learn/learn_screen.dart';
import '../chat/chats_screen.dart';
import '../profile/profile_screen.dart';
import '../chat/chat_room.dart';
import '../../state/app_state.dart';
import '../tutorial/tutorial_screen.dart';
import '../people/exchange_strings.dart';

/// 다른 화면에서 탭을 바꿀 때(예: 언어 친구 홈의 "AI와 연습하기" → 0 학습). 값은 뜻 번호.
final shellTab = ValueNotifier<int?>(null);

class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0, this.openPersonaChat = false});

  /// Landing tab (0=학습, 1=대화, 2=언어 교환, 3=프로필) — 2026-11-27 학습 중심으로 순서를 바꿨다.
  final int initialIndex;

  /// After onboarding we land on Chats and auto-open the chosen AI persona's
  /// chat room (per PM: 스와이프 대신 챗방 직행).
  final bool openPersonaChat;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // 탭 번호는 뜻으로 둔다(0 학습 · 1 대화 · 2 언어 친구 · 3 프로필) — 화면 순서는 build 에서 정한다.
  // null = 아직 고르지 않음 → 맨 앞 탭(언어 친구가 열려 있으면 그것, 2026-12-19 사용자 "언어친구가 홈으로").
  late int? _tab = widget.initialIndex == 0 ? null : (widget.initialIndex >= 2 ? 3 : widget.initialIndex);

  @override
  void initState() {
    super.initState();
    people.addListener(_onPeople);
    account.addListener(_onPeople);
    shellTab.addListener(_onShellTab);
    _syncTab();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // 기능 소개(튜토리얼)를 아직 안 본 사람에게 전부 보여 준다 — 새로 가입한 사람은 온보딩 직후,
      // 이미 쓰던 사람은 업데이트 뒤 처음 열 때 한 번(2026-12-13). 그 뒤 새 가입자는 대화방을 연다.
      // 2026-12-27(듀엣 리뷰 뒤 사용자 선택): 처음에는 첫 장만 — 새 가입자가 찾기 화면에 바로 닿게. 전체는 프로필 > 사용 방법.
      if (!await TutorialScreen.seen() && mounted) await TutorialScreen.open(context, firstOnly: true);
      if (widget.openPersonaChat && mounted) _openPersonaChat();
      // 알림 권한: 언어 교환이 켜져 있으면 첫 인사를 보낸 직후에 묻는다(person_widgets `askPushAfterHello`).
      // 언어 교환이 없는 계정(만 18세 미만 등)은 예전처럼 처음 한 번.
      if (!account.peopleEnabled && !push.asked && const String.fromEnvironment('SHOT_REQ').isEmpty) push.enable();
    });
  }

  void _onPeople() {
    if (!mounted) return;
    setState(() {});
    _syncTab();
  }

  // 화면 순서(뜻 번호). 언어 교환(사람)은 서버 스위치가 켜져 있을 때만 탭으로 보인다.
  // 2026-12-27 구조 개편(듀엣 리뷰, 사용자 결정): 찾기(지도와 목록) · 채팅 · 연습 · 나.
  List<int> get _order => account.peopleEnabled ? const [2, 1, 0, 3] : const [0, 1, 3];

  /// 지금 탭(뜻 번호)을 [currentTab] 에 알린다 — 오른쪽 칸의 빈 안내 글이 탭에 따라 바뀐다. build 밖에서만 부른다.
  void _syncTab() {
    final order = _order;
    final t = _tab ?? order.first;
    currentTab.value = order.contains(t) ? t : order.first;
  }

  void _onShellTab() {
    final t = shellTab.value;
    if (t == null || !mounted) return;
    shellTab.value = null;
    setState(() => _tab = t);
    _syncTab();
  }

  @override
  void dispose() {
    shellTab.removeListener(_onShellTab);
    people.removeListener(_onPeople);
    account.removeListener(_onPeople);
    super.dispose();
  }

  void _openPersonaChat() {
    final p = appState.persona;
    // 일상대화 친구는 자기 언어로 말한다 — 그 방의 학습언어 = 친구의 언어.
    final lang = p.id == 'coach' ? appState.targetLang : p.targetLang;
    openScreen(context, (_) => ChatRoom(
        title: '${p.name} · ${p.tagline}',
        photoSeed: p.avatarSeed,
        isPersona: true,
        partnerNative: lang,
        myTarget: lang,
        online: true,
      ));
  }

  static const _tabs = [
    _TabDef(Icons.fitness_center_rounded, Icons.fitness_center_outlined, 1),
    _TabDef(Icons.mode_comment_rounded, Icons.mode_comment_outlined, 2),
    _TabDef(Icons.travel_explore_rounded, Icons.travel_explore_outlined, 0),
    _TabDef(Icons.person_rounded, Icons.person_outline_rounded, 3),
  ];

  @override
  Widget build(BuildContext context) {
    final withPeople = account.peopleEnabled;
    // 채팅이 둘째 탭이고 받은 인사도 거기로 옮겼다.
    final order = _order;
    const screens = <Widget>[LearnScreen(), ChatsScreen(), PeopleScreen(), ProfileScreen()];
    final pages = [for (final t in order) screens[t]];
    final tabs = [for (final t in order) _tabs[t]];
    final at = order.indexOf(_tab ?? order.first);
    final index = at < 0 ? 0 : at;
    return TwoPane(master: Scaffold(
      backgroundColor: AppColors.bg,
      // 두 화면일 때는 오른쪽 칸의 키보드가 왼쪽 탭 화면을 줄이지 않게 한다(오른쪽 칸은 스스로 키보드를 피한다).
      resizeToAvoidBottomInset: !isTwoPane(context),
      // 화면 언어(한국어 ↔ 영어)가 바뀌면 탭 화면을 새로 만든다 — 탭들이 const 라 그대로 두면 글자가 안 바뀐다.
      body: ListenableBuilder(
        listenable: appState,
        builder: (_, _) => KeyedSubtree(
          key: ValueKey(uiLang),
          child: IndexedStack(index: index, children: pages),
        ),
      ),
      bottomNavigationBar: _BottomNav(
        index: index,
        tabs: tabs,
        unread: withPeople ? people.unread + people.likesMe : 0, // 안 읽은 메시지 + 답을 기다리는 받은 인사
        likesAt: -1,
        unreadAt: order.indexOf(1),
        onTap: (i) {
          setState(() => _tab = order[i]);
          _syncTab();
        },
      ),
    ));
  }
}

class _TabDef {
  final IconData active;
  final IconData inactive;
  final int name;
  const _TabDef(this.active, this.inactive, this.name);
  String get label => [EX.tabFind, EX.tabPractice, EX.tabChats, EX.tabMe][name];
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.tabs, required this.onTap, this.unread = 0, this.likes = 0, this.likesAt = 2, this.unreadAt = 1});
  final int unreadAt; // 안 읽은 메시지 배지를 붙일 탭(대화)
  final int likesAt; // 받은 인사 배지를 붙일 탭(언어 교환) — 없으면 -1
  final int unread; // 사람 방의 안 읽은 메시지
  final int likes; // 받은 인사
  final int index;
  final List<_TabDef> tabs;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line, width: 1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14161B).withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: _NavItem(
                    def: tabs[i],
                    selected: i == index,
                    badge: i == unreadAt ? unread : (i == likesAt ? likes : 0),
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.def,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });
  final _TabDef def;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    // 아이콘 + 이름(2026-12-20 — 탭이 무엇인지 바로 읽히게).
    final color = selected ? AppColors.ink : const Color(0xFFB7BAC2);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Icon(selected ? def.active : def.inactive, color: color, size: 24),
            ),
            if (badge > 0)
              Positioned(
                right: -8,
                top: -3,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.coral,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(def.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: color)),
      ]),
    );
  }
}
