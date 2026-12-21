import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../data/persona_tags.dart';
import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../../services/chatlish_api.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/two_pane.dart';
import '../../widgets/ui_kit.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../learn/learn_screen.dart' show showBotPreview;
import 'seg_sheet.dart';

/// AI 친구·코치 찾기(2026-12-11). 학습 언어를 쓰는 봇 안에서 이름·나라·도시·직업·취미·MBTI·
/// 관심사 태그(21개 언어 이름)·성별·나이대로 찾는다. 'AI 챗봇' 처럼 치면 모두 나온다.
class BotSearchScreen extends StatefulWidget {
  const BotSearchScreen({super.key, this.initialTag});
  final String? initialTag;

  @override
  State<BotSearchScreen> createState() => _BotSearchScreenState();
}

class _BotSearchScreenState extends State<BotSearchScreen> {
  final _ctl = TextEditingController();
  String _q = '';
  /// 고른 추천 검색어(2026-12-13). 열쇠 = 묶음:값 — g 성별 · a 나이대 · k 종류 · p 외향/내향 · d 대화 성향 · t 관심사 태그.
  /// 태그는 여러 개를 겹쳐 고르고(모두 맞아야 함), 나머지 묶음은 하나씩만 고른다.
  late final Set<String> _chips = {if (widget.initialTag != null) 't:${widget.initialTag}'};
  int _shown = 40;
  bool _allTags = false;
  bool _picked = false;

  late final List<Bot> _pool = [
    ...BotRepository.all.where(
      (b) => b.isCoach && b.lang == appState.targetLang,
    ),
    ...BotRepository.all.where(
      (b) => !b.isCoach && b.lang == appState.targetLang,
    ),
  ];

  late final List<String> _tagKeys = () {
    final count = <String, int>{};
    for (final b in _pool) {
      for (final k in PersonaTags.of(b.id)) {
        count[k] = (count[k] ?? 0) + 1;
      }
    }
    return count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!));
  }();

  static const _fixed = ['a:me', 'g:F', 'g:M', 'a:20', 'a:30', 'a:40', 'k:friend', 'k:coach', 'p:E', 'p:I', 'd:1', 'd:3'];

  String _label(String c) => switch (c) {
        'a:me' => fs('my_age'),
        'g:F' => fs('women'),
        'g:M' => fs('men'),
        'a:20' => fs('a20'),
        'a:30' => fs('a30'),
        'a:40' => fs('a40'),
        'k:friend' => fs('friend'),
        'k:coach' => fs('coach'),
        'p:E' => fs('extro'),
        'p:I' => fs('intro'),
        'd:1' => fs('calm'),
        'd:3' => fs('leads'),
        _ => '#${PersonaTags.label(c.substring(2))}',
      };

  static bool _chipOk(Bot b, String c) {
    final v = c.substring(2);
    switch (c[0]) {
      case 'g':
        return b.gender == v;
      case 'k':
        return b.isCoach == (v == 'coach');
      case 'p':
        return !b.isCoach && b.mbti.toUpperCase().startsWith(v);
      case 'd':
        return !b.isCoach && b.drive == int.parse(v);
      case 't':
        return PersonaTags.of(b.id).contains(v);
      case 'a':
        if (b.isCoach) return false;
        if (v == 'me') {
          // 내 또래: 같은 나이대. 10대는 가장 어린 친구들(24세 이하), 50대 이상은 45세 이상.
          return switch (appState.myAge) {
            '10' => b.age <= 24,
            '50' => b.age >= 45,
            '' => true,
            final a => b.age >= int.parse(a) && b.age < int.parse(a) + 10,
          };
        }
        final d = int.parse(v);
        return d == 40 ? b.age >= 40 : b.age >= d && b.age < d + 10;
    }
    return true;
  }

  List<Bot> _match(Iterable<String> chips) =>
      _pool.where((b) => chips.every((c) => _chipOk(b, c)) && PersonaTags.matches(b, _q)).toList();

  List<Bot> get _results => _match(_chips);

  /// 지금 고른 것에 더했을 때 한 명이라도 남는 추천 검색어만 보여 준다 — 겹쳐 골라도 늘 누군가가 나온다.
  List<String> get _offer {
    final all = [..._fixed, for (final k in _tagKeys) 't:$k'];
    return [
      for (final c in all)
        if (_chips.contains(c) || _match(_with(c)).isNotEmpty) c,
    ];
  }

  Set<String> _with(String c) => {
        for (final x in _chips)
          if (c[0] == 't' || x[0] != c[0]) x,
        c,
      };

  Future<void> _toggle(String c) async {
    if (_chips.contains(c)) {
      setState(() => _chips.remove(c));
      return;
    }
    if (c == 'a:me' && appState.myAge.isEmpty) {
      await showSegSheet(context);
      if (!mounted || appState.myAge.isEmpty) return;
    }
    final next = _with(c);
    setState(() {
      _chips
        ..clear()
        ..addAll(next);
      _shown = 40;
    });
  }

  /// 어떤 검색어로 누구를 찾는지 — 서버는 계정 번호 없이 묶음별 합계에만 더한다.
  void _log([String? picked]) {
    if (_q.isEmpty && _chips.isEmpty) return;
    ChatlishApi.logEvent('search', {
      'lang': appState.targetLang,
      if (_q.isNotEmpty) 'q': _q,
      'chips': _chips.toList(),
      if (picked != null) 'picked': picked,
    });
  }

  @override
  void dispose() {
    if (!_picked) _log();
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _tap(Bot b) async {
    final started = appState.matchedBots.contains(b.id);
    if (!started && !await showBotPreview(context, b)) return;
    if (!mounted) return;
    _picked = true;
    _log(b.id);
    appState.addMatchedBot(b.id);
    await openScreen(context, (_) => botChatRoom(b));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final res = _results;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        titleSpacing: 0,
        title: TextField(
          key: const Key('bot_search_field'),
          controller: _ctl,
          autofocus: widget.initialTag == null,
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() {
            _q = v.trim();
            _shown = 40;
          }),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: botSearchHint(),
            hintStyle: const TextStyle(color: AppColors.inkFaint),
          ),
          style: const TextStyle(fontSize: 16, color: AppColors.ink),
        ),
        actions: [
          if (_q.isNotEmpty)
            IconButton(
              onPressed: () => setState(() {
                _ctl.clear();
                _q = '';
              }),
              icon: const Icon(Icons.close_rounded, color: AppColors.inkSoft),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Row(
            children: [
              Text(fs('suggest'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(fs('hint_multi'),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
              ),
              if (_chips.isNotEmpty)
                Tappable(
                  onTap: () => setState(_chips.clear),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: Text(fs('reset'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Builder(builder: (context) {
            final offer = _offer;
            final fixed = offer.where((c) => c[0] != 't').toList();
            final tags = offer.where((c) => c[0] == 't').toList();
            final shownTags = _allTags ? tags : [...tags.where(_chips.contains), ...tags.where((c) => !_chips.contains(c)).take(8)];
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in [...fixed, ...shownTags])
                  PillChip(
                    key: Key('chip_$c'),
                    label: _label(c),
                    selected: _chips.contains(c),
                    dense: true,
                    accent: c[0] == 't' ? AppColors.coral : AppColors.teal,
                    onTap: () => _toggle(c),
                  ),
                if (!_allTags && tags.length > shownTags.length)
                  PillChip(
                    key: const Key('chip_more'),
                    label: '+${tags.length - shownTags.length}',
                    dense: true,
                    onTap: () => setState(() => _allTags = true),
                  ),
              ],
            );
          }),
          const SizedBox(height: 14),
          Text(
            res.isEmpty
                ? tr(
                    '찾는 AI 친구가 없어요',
                    'No AI friends found',
                    ja: '見つかりませんでした',
                    zh: '没有找到',
                    tw: '沒有找到',
                    /*L10N*/ x: {
                      'ar': 'لم يتم العثور على أصدقاء AI',
                      'de': 'Keine AI-Freunde gefunden',
                      'el': 'Δεν βρέθηκαν AI φίλοι',
                      'es': 'No se encontraron amigos AI',
                      'fa': 'دوست AI پیدا نشد',
                      'fil': 'Walang nahanap na AI friend',
                      'fr': 'Aucun ami IA trouvé',
                      'hi': 'कोई AI दोस्त नहीं मिला',
                      'hu': 'Nincs találat',
                      'id': 'Teman AI tidak ditemukan',
                      'it': 'Nessun amico AI trovato',
                      'pl': 'Nie znaleziono znajomych AI',
                      'pt': 'Nenhum amigo AI encontrado',
                      'ru': 'Никого не нашли',
                      'th': 'ไม่พบเพื่อน AI',
                      'tr': 'AI arkadaş bulunamadı',
                      'vi': 'Không tìm thấy bạn AI',
                      'kk': 'AI достар табылмады',
                      'km': 'រកមិនឃើញមិត្ត AI ទេ',
                      'lo': 'ບໍ່ພົບໝູ່ AI',
                      'mn': 'AI найз олдсонгүй',
                      'ms': 'Tiada kawan AI ditemui',
                      'my': 'AI သူငယ်ချင်း ရှာမတွေ့ပါ',
                      'nl': 'Geen AI-vrienden gevonden',
                      'uz': 'AI doʻst topilmadi',
                    } /*END*/,
                  )
                : tr(
                    '${res.length}명',
                    '${res.length} found',
                    ja: '${res.length}人',
                    zh: '${res.length} 位',
                    tw: '${res.length} 位',
                    /*L10N*/ x: {
                      'ar': '${res.length}',
                      'de': '${res.length} gefunden',
                      'el': '${res.length} βρέθηκαν',
                      'es': '${res.length} encontrados',
                      'fa': '${res.length} نفر',
                      'fil': '${res.length} ang nahanap',
                      'fr': '${res.length} trouvés',
                      'hi': '${res.length} मिले',
                      'hu': '${res.length} találat',
                      'id': '${res.length} ditemukan',
                      'it': '${res.length} trovati',
                      'pl': 'Znaleziono: ${res.length}',
                      'pt': '${res.length} encontrados',
                      'ru': 'Найдено: ${res.length}',
                      'th': 'พบ ${res.length} คน',
                      'tr': '${res.length} sonuç',
                      'vi': 'Tìm thấy ${res.length}',
                      'kk': '${res.length} табылды',
                      'km': 'រកឃើញ ${res.length}',
                      'lo': 'ພົບ ${res.length} ຄົນ',
                      'mn': '${res.length} олдлоо',
                      'ms': '${res.length} ditemui',
                      'my': '${res.length} ဦး တွေ့ပါတယ်',
                      'nl': '${res.length} gevonden',
                      'uz': '${res.length} ta topildi',
                    } /*END*/,
                  ),
            style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint),
          ),
          for (final b in res.take(_shown)) _row(b),
          if (res.length > _shown)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _shown += 40),
                child: Text(
                  tr('더 보기', 'Show more', ja: 'もっと見る', zh: '查看更多', tw: '查看更多'),
                  style: const TextStyle(
                    color: AppColors.tealDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Bot b) {
    final started = appState.matchedBots.contains(b.id);
    final tags = PersonaTags.labelsOf(b);
    return Tappable(
      scale: 0.99,
      onTap: () => _tap(b),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            BotAvatar(botId: b.id, size: 48, radius: 14),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          b.isCoach
                              ? '${b.name} · ${b.job}'
                              : '${b.name} · ${b.place}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Tag(text: 'AI', color: AppColors.inkFaint),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    b.isCoach
                        ? b.intro
                        : [
                            if (b.age > 0) '${b.age}',
                            b.mbti,
                            b.job,
                          ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      tags.map((t) => '#$t').join('  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.coral,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (started)
              Tag(
                text: tr('이어 하기', 'Continue', ja: '続きから', zh: '继续', tw: '繼續'),
                color: AppColors.teal,
              ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}

String botSearchHint() => tr(
              '이름 · 나라 · 관심사 · MBTI',
              'Name · country · interest · MBTI',
              ja: '名前 · 国 · 趣味 · MBTI',
              zh: '名字 · 国家 · 兴趣 · MBTI',
              tw: '名字 · 國家 · 興趣 · MBTI',
              /*L10N*/ x: {
                'ar': 'الاسم · البلد · الاهتمام · MBTI',
                'de': 'Name · Land · Interesse · MBTI',
                'el': 'Όνομα · χώρα · ενδιαφέρον · MBTI',
                'es': 'Nombre · país · interés · MBTI',
                'fa': 'نام · کشور · علاقه · MBTI',
                'fil': 'Pangalan · bansa · hilig · MBTI',
                'fr': 'Nom · pays · intérêt · MBTI',
                'hi': 'नाम · देश · रुचि · MBTI',
                'hu': 'Név · ország · érdeklődés · MBTI',
                'id': 'Nama · negara · minat · MBTI',
                'it': 'Nome · paese · interesse · MBTI',
                'pl': 'Imię · kraj · zainteresowanie · MBTI',
                'pt': 'Nome · país · interesse · MBTI',
                'ru': 'Имя · страна · интерес · MBTI',
                'th': 'ชื่อ · ประเทศ · ความสนใจ · MBTI',
                'tr': 'Ad · ülke · ilgi alanı · MBTI',
                'vi': 'Tên · quốc gia · sở thích · MBTI',
                'kk': 'Есім · ел · қызығушылық · MBTI',
                'km': 'ឈ្មោះ · ប្រទេស · ចំណាប់អារម្មណ៍ · MBTI',
                'lo': 'ຊື່ · ປະເທດ · ຄວາມສົນໃຈ · MBTI',
                'mn': 'Нэр · улс · сонирхол · MBTI',
                'ms': 'Nama · negara · minat · MBTI',
                'my': 'အမည် · နိုင်ငံ · စိတ်ဝင်စားမှု · MBTI',
                'nl': 'Naam · land · interesse · MBTI',
                'uz': 'Ism · davlat · qiziqish · MBTI',
              } /*END*/,
            );

String botSearchTitle() => tr('AI 연습 상대 찾기', 'Find an AI practice partner', ja: 'AIの練習相手を探す', zh: '找 AI 练习对象', tw: '找 AI 練習對象', /*L10N*/ x: {
      'ar': 'ابحث عن صديق AI', 'de': 'AI-Freund finden', 'el': 'Βρες AI φίλο', 'es': 'Busca un amigo AI',
      'fa': 'پیدا کردن دوست AI', 'fil': 'Maghanap ng AI friend', 'fr': 'Trouver un ami AI', 'hi': 'AI दोस्त खोजें',
      'hu': 'AI-barát keresése', 'id': 'Cari teman AI', 'it': 'Trova un amico AI', 'pl': 'Znajdź znajomego AI',
      'pt': 'Encontre um amigo AI', 'ru': 'Найти AI-друга', 'th': 'ค้นหาเพื่อน AI', 'tr': 'AI arkadaş bul', 'vi': 'Tìm bạn AI',
  'kk': 'AI дос табу',
  'km': 'រកមិត្ត AI',
  'lo': 'ຊອກຫາໝູ່ AI',
  'mn': 'AI найз хайх',
  'ms': 'Cari kawan AI',
  'my': 'AI သူငယ်ချင်း ရှာရန်',
  'nl': 'Zoek een AI-vriend',
  'uz': 'AI doʻst topish',
    } /*END*/);

/// 탭 화면에 두는 큰 찾기 칸(2026-12-12 "AI 챗봇 찾기 기능을 좀 더 크게"). 누르면 찾기 화면이 열리고,
/// [tags] 를 켜면 아래에 관심사 태그 줄이 붙어 누른 태그로 바로 걸러 연다.
class BotSearchEntry extends StatelessWidget {
  const BotSearchEntry({super.key, this.tags = false, this.onClosed});
  final bool tags;
  final VoidCallback? onClosed;

  void _go(BuildContext context, [String? tag]) =>
      openScreen(context, (_) => BotSearchScreen(initialTag: tag)).then((_) => onClosed?.call());

  @override
  Widget build(BuildContext context) {
    final bar = Tappable(
      onTap: () => _go(context),
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.teal.withValues(alpha: 0.55), width: 1.5),
          boxShadow: [BoxShadow(color: AppColors.teal.withValues(alpha: 0.10), blurRadius: 14, offset: const Offset(0, 4))],
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [AppColors.teal, AppColors.coral]),
            ),
            child: const Icon(Icons.search_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(botSearchTitle(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 1),
                Text(botSearchHint(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.inkFaint)),
              ],
            ),
          ),
        ]),
      ),
    );
    if (!tags) return bar;
    final count = <String, int>{};
    for (final b in BotRepository.all.where((b) => !b.isCoach && b.lang == appState.targetLang)) {
      for (final k in PersonaTags.of(b.id)) {
        count[k] = (count[k] ?? 0) + 1;
      }
    }
    final keys = count.keys.toList()..sort((a, b) => count[b]!.compareTo(count[a]!));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      bar,
      if (keys.isNotEmpty) ...[
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: keys.length > 12 ? 12 : keys.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) => Tappable(
              onTap: () => _go(context, keys[i]),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(18)),
                child: Text('#${PersonaTags.label(keys[i])}',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.coral)),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}
