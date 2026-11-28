import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/people_service.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'people_map_view.dart';
import 'person_widgets.dart';
import 'profile_edit_screen.dart';
import 'safety_screen.dart';

/// 언어 친구 찾기 탭(사람). 프로필이 없으면 만들기 안내, 있으면 찾기(목록)·지도·받은 인사.
/// 청소년 구역은 찾기·받은 인사만(위치 기능과 유료 매칭 기능이 없다).
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  String _mode = 'find';
  List<Person>? _deck;
  bool _deckBusy = false;
  (int, List<Person>?)? _likes;

  @override
  void initState() {
    super.initState();
    people.addListener(_changed);
    progress.addListener(_changed);
    if (people.hasProfile) _loadDeck();
  }

  bool _hadProfile = people.hasProfile;
  void _changed() {
    if (!mounted) return;
    if (people.hasProfile && !_hadProfile) _loadDeck(); // 방금 프로필을 만들었다
    _hadProfile = people.hasProfile;
    setState(() {});
  }

  @override
  void dispose() {
    people.removeListener(_changed);
    progress.removeListener(_changed);
    super.dispose();
  }

  Future<void> _loadDeck() async {
    if (_deckBusy) return;
    _deckBusy = true;
    try {
      final d = await people.deck();
      if (mounted) {
        setState(() => _deck = d);
      }
    } on PeopleError catch (e) {
      if (mounted) {
        setState(() => _deck = const []);
        if (e.limit != 'profile') toast(context, e.message);
      }
    } finally {
      _deckBusy = false;
    }
  }

  Future<void> _loadLikes() async {
    try {
      final r = await people.likesMeList();
      if (mounted) setState(() => _likes = r);
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  void _setMode(String m) {
    setState(() => _mode = m);
    if (m == 'likes') _loadLikes();
    if (m == 'find' && (_deck == null || _deck!.isEmpty)) _loadDeck();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: !people.loaded
          ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.teal))
          : !people.hasProfile
              ? _gate()
              : _hub(),
    );
  }

  // ---- 프로필이 없을 때 ------------------------------------------------------
  Widget _gate() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      children: [
        Text('언어 친구 찾기', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 10),
        const Text('내 모국어를 배우는 사람과, 내가 배우는 언어를 쓰는 사람을 만나 서로 가르쳐 주는 곳이에요.',
            style: TextStyle(fontSize: 14.5, height: 1.55, color: AppColors.inkSoft)),
        const SizedBox(height: 22),
        for (final (icon, title, sub) in const [
          (Icons.waving_hand_rounded, '서로 인사하면 대화방이 열려요', '한쪽만 인사해서는 메시지를 보낼 수 없어요'),
          (Icons.shield_outlined, '청소년과 성인은 서로 보이지 않아요', '만 14~17세는 청소년 구역에서 아바타로만 만나요'),
          (Icons.verified_user_outlined, '사진인증으로 본인 사진을 확인해요', '셀카 두 장으로 자동 확인, 사진은 저장하지 않아요'),
          (Icons.flag_outlined, '신고·차단은 어디서나 두 번이면 돼요', '대화는 신고 확인을 위해 90일 동안 보관돼요'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, size: 20, color: AppColors.tealDeep),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        if (people.offline)
          GhostButton(label: '연결하지 못했어요 — 다시 시도', onTap: () => people.init())
        else
          GradientButton(
            label: '프로필 만들기',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
          ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SafetyScreen())),
            child: const Text('이용 규칙 보기', style: TextStyle(color: AppColors.inkSoft)),
          ),
        ),
      ],
    );
  }

  // ---- 프로필이 있을 때 ------------------------------------------------------
  Widget _hub() {
    final me = people.me!;
    final modes = <(String, String)>[
      ('find', '찾기'),
      if (!me.minor) ('map', '지도'),
      ('likes', people.likesMe > 0 ? '받은 인사 ${people.likesMe}' : '받은 인사'),
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 8, 2),
        child: Row(children: [
          Text('언어 친구', style: Theme.of(context).textTheme.headlineSmall),
          if (me.minor) const Padding(padding: EdgeInsets.only(left: 8), child: Tag(text: '청소년 구역', color: AppColors.indigo)),
          const Spacer(),
          if (people.hellosLeft >= 0)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Tag(text: '오늘 인사 ${people.hellosLeft}/${people.hellosPerDay}', color: people.hellosLeft == 0 ? AppColors.coral : AppColors.inkSoft),
            ),
          IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
              icon: const Icon(Icons.person_outline_rounded, color: AppColors.ink, size: 22)),
          IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SafetyScreen())),
              icon: const Icon(Icons.shield_outlined, color: AppColors.ink, size: 21)),
        ]),
      ),
      if (me.status != 'active')
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.coralSoft, borderRadius: BorderRadius.circular(12)),
          child: Text(
              me.status == 'banned'
                  ? '이용이 정지된 계정이에요.'
                  : me.status == 'suspended'
                      ? '이용이 잠시 멈춰 있어요. 기간이 끝나면 다시 쓸 수 있습니다.'
                      : '신고가 접수되어 운영자가 확인하는 동안 다른 사람에게 보이지 않아요.',
              style: const TextStyle(fontSize: 13, color: AppColors.coralDeep)),
        ),
      SizedBox(
        height: 46,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
          children: [
            for (final m in modes)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: PillChip(label: m.$2, selected: _mode == m.$1, dense: true, accent: AppColors.ink, onTap: () => _setMode(m.$1)),
              ),
          ],
        ),
      ),
      Expanded(
        child: switch (_mode) {
          'map' => me.hasLoc && me.showMap ? const PeopleMapView() : _locationOff(),
          'likes' => _likesView(),
          _ => _findView(),
        },
      ),
    ]);
  }

  Widget _empty(IconData icon, String title, String sub, {Widget? action}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 44, color: AppColors.inkFaint),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 6),
            Text(sub, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkSoft)),
            if (action != null) ...[const SizedBox(height: 16), action],
          ]),
        ),
      );

  // ---- 찾기(목록) -------------------------------------------------------------
  Widget _findView() {
    final me = people.me!;
    final needPhoto = !me.minor && me.photos.isEmpty;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
        child: Row(children: [
          Tappable(
            onTap: _openFilters,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                  color: people.filters.any ? AppColors.tealSoft : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: people.filters.any ? AppColors.teal : AppColors.line)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.tune_rounded, size: 15, color: people.filters.any ? AppColors.tealDeep : AppColors.inkSoft),
                const SizedBox(width: 5),
                Text(people.filters.any ? '필터 적용 중' : '필터',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: people.filters.any ? AppColors.tealDeep : AppColors.inkSoft)),
              ]),
            ),
          ),
          const Spacer(),
          if (needPhoto || (people.verifyRequired && !me.minor && !me.verified))
            Flexible(
              child: Tappable(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())),
                child: Text(needPhoto ? '사진을 올리면 더 많이 인사받아요 ›' : '사진인증을 해야 남에게 보여요 ›',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.coral)),
              ),
            ),
        ]),
      ),
      Expanded(
        child: _deck == null
            ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.teal))
            : _deck!.isEmpty
                ? _empty(Icons.people_outline_rounded, '지금은 더 볼 사람이 없어요',
                    people.filters.any ? '필터를 넓혀 보세요.' : '새 언어 친구가 오면 여기에 보여요.\n그동안 학습 탭에서 AI 와 연습해 보세요.',
                    action: GhostButton(label: '다시 찾기', height: 44, onTap: _loadDeck))
                : RefreshIndicator(
                    onRefresh: _loadDeck,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                      itemCount: _deck!.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.lineSoft),
                      itemBuilder: (_, i) => PersonRow(person: _deck![i], onChanged: _loadDeck),
                    ),
                  ),
      ),
    ]);
  }

  // ---- 필터 -----------------------------------------------------------------
  Future<void> _openFilters() async {
    final f = people.filters;
    final city = TextEditingController(text: f.city);
    final minor = people.me!.minor;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        Widget lang(String label, String value, ValueChanged<String> on) => ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(label, style: const TextStyle(fontSize: 14.5)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (value.isNotEmpty) LangFlag(lang: value, size: 18, ring: false),
                const SizedBox(width: 6),
                Text(value.isEmpty ? '모두' : Language.byCode(value).native, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (value.isNotEmpty) IconButton(onPressed: () => set(() => on('')), icon: const Icon(Icons.close_rounded, size: 16)),
              ]),
              onTap: () async {
                final c = await pickLanguage(ctx, title: label);
                if (c != null) set(() => on(c));
              },
            );
        Widget proRow(Widget child) => people.isPro
            ? child
            : GestureDetector(
                onTap: () => showUpgradeSheet(ctx, trigger: '도시·나이·원어민만·인증된 사람만 필터는 Pro 기능이에요'),
                child: AbsorbPointer(child: Opacity(opacity: 0.45, child: child)),
              );
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('필터', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              lang('상대의 모국어', f.native, (v) => f.native = v),
              lang('상대가 배우는 언어', f.learning, (v) => f.learning = v),
              const SizedBox(height: 6),
              const Text('상대의 수준', style: TextStyle(fontSize: 13, color: AppColors.inkSoft)),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final lv in const ['', 'A1', 'A2', 'B1', 'B2', 'C1'])
                  PillChip(label: lv.isEmpty ? '모두' : lv, selected: f.level == lv, dense: true, accent: AppColors.teal, onTap: () => set(() => f.level = lv)),
              ]),
              const SizedBox(height: 12),
              DropdownButton<String>(
                value: f.country,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: '', child: Text('나라: 모두')),
                  for (final c in countries) DropdownMenuItem(value: c.$1, child: Text(c.$2)),
                ],
                onChanged: (v) => set(() => f.country = v ?? ''),
              ),
              if (!minor) ...[
                const SizedBox(height: 14),
                Row(children: [
                  const Text('Pro 필터', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.coral)),
                  if (!people.isPro) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.lock_rounded, size: 14, color: AppColors.coral)),
                ]),
                proRow(Column(children: [
                  TextField(controller: city, decoration: const InputDecoration(labelText: '도시(예: Tokyo)', isDense: true)),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text('나이 ${f.ageMin}~${f.ageMax >= 99 ? '제한 없음' : f.ageMax}', style: const TextStyle(fontSize: 13.5)),
                    Expanded(
                      child: RangeSlider(
                        min: 18,
                        max: 70,
                        divisions: 52,
                        activeColor: AppColors.teal,
                        values: RangeValues(f.ageMin.toDouble(), (f.ageMax >= 99 ? 70 : f.ageMax).toDouble()),
                        onChanged: (v) => set(() {
                          f.ageMin = v.start.round();
                          f.ageMax = v.end.round() >= 70 ? 99 : v.end.round();
                        }),
                      ),
                    ),
                  ]),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeThumbColor: AppColors.teal,
                      title: const Text('내가 배우는 언어의 원어민만'),
                      value: f.nativeOnly,
                      onChanged: (v) => set(() => f.nativeOnly = v)),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeThumbColor: AppColors.teal,
                      title: const Text('사진인증된 사람만'),
                      value: f.verifiedOnly,
                      onChanged: (v) => set(() => f.verifiedOnly = v)),
                ])),
              ],
              const SizedBox(height: 12),
              GradientButton(label: '적용', onTap: () => Navigator.pop(ctx)),
            ]),
          ),
        );
      }),
    );
    f.city = people.isPro ? city.text.trim() : '';
    if (mounted) {
      setState(() => _deck = null);
      _loadDeck();
    }
  }

  // ---- 위치 꺼짐 -----------------------------------------------------------
  Widget _locationOff() => _empty(
        Icons.location_off_outlined,
        '위치가 꺼져 있어요',
        '위치를 켠 사람끼리만 지도를 볼 수 있어요.\n정확한 좌표가 아니라 약 1km 칸 번호만 서버에 둡니다.',
        action: GradientButton(
          label: '내 위치 켜기',
          height: 46,
          onTap: () async {
            final r = await people.updateLocation();
            if (!mounted) return;
            if (r == 'ok') {
              setState(() {});
            } else {
              toast(context, switch (r) {
                'denied' => '위치 권한이 꺼져 있어요 — 설정에서 허용해 주세요',
                'off' => '폰의 위치 기능이 꺼져 있어요',
                _ => '위치를 읽지 못했어요',
              });
            }
          },
        ),
      );

  // ---- 받은 인사 -------------------------------------------------------------
  Widget _likesView() {
    final l = _likes;
    if (l == null) return const Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.teal));
    if (l.$1 == 0) return _empty(Icons.waving_hand_outlined, '아직 받은 인사가 없어요', '프로필을 채우고 먼저 인사해 보세요.');
    if (l.$2 == null) {
      return _empty(
        Icons.waving_hand_rounded,
        '${l.$1}명이 나에게 인사했어요',
        people.me!.minor ? '찾기에서 만나 서로 인사하면 대화방이 열려요.' : '누가 인사했는지 보는 것은 Pro 기능이에요.\n찾기에서 만나 서로 인사하면 대화방이 열려요.',
        action: people.me!.minor
            ? null
            : GradientButton(label: 'Pro 로 모두 보기', height: 46, onTap: () => showUpgradeSheet(context, trigger: '나에게 인사한 사람 보기는 Pro 기능이에요')),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      itemCount: l.$2!.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: AppColors.lineSoft),
      itemBuilder: (_, i) => PersonRow(person: l.$2![i], onChanged: _loadLikes),
    );
  }
}
