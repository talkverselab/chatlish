import 'package:flutter/material.dart';

import '../../data/bot_repository.dart';
import '../../state/app_state.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/two_pane.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../../l10n/tr.dart';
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
  bool _mapNeedsLoc = false; // 서버가 "위치를 켜야 한다"고 답했을 때만 위치 안내를 보인다(지도 전체 공개 중에는 위치 없이도 본다)
  /// 내 수준 튜터 → 나머지 순서로 코치 5명(배우는 언어).
  List<Bot> get _coaches {
    final pool = BotRepository.all
        .where((b) => b.isCoach && b.lang == appState.targetLang)
        .toList();
    int rank(Bot b) => b.level.isNotEmpty
        ? (b.level == appState.level ? 0 : 3)
        : (b.goal.isNotEmpty && appState.goals.contains(b.goal) ? 1 : 2);
    final order = {for (var i = 0; i < pool.length; i++) pool[i].id: i};
    pool.sort(
      (a, b) => rank(a) != rank(b)
          ? rank(a).compareTo(rank(b))
          : order[a.id]!.compareTo(order[b.id]!),
    );
    return pool.take(5).toList();
  }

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
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.teal,
              ),
            )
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
        Text(
          tr(
            '언어 친구 찾기',
            'Find language partners',
            ja: '言語パートナーを探す',
            zh: '寻找语伴',
            tw: '尋找語伴',
          ),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Text(
          tr(
            '내 모국어를 배우는 사람과, 내가 배우는 언어를 쓰는 사람을 만나 서로 가르쳐 주는 곳이에요.',
            "Meet people who are learning your native language and people who speak the language you're learning, and teach each other.",
            ja: 'あなたの母語を学んでいる人や、あなたが学んでいる言語を話す人と出会い、お互いに教え合う場所です。',
            zh: '在这里可以认识正在学习你母语的人，以及说你所学语言的人，互相教对方。',
            tw: '在這裡可以認識正在學習你母語的人，以及說你所學語言的人，互相教對方。',
          ),
          style: const TextStyle(
            fontSize: 14.5,
            height: 1.55,
            color: AppColors.inkSoft,
          ),
        ),
        const SizedBox(height: 22),
        for (final (icon, title, sub) in [
          (
            Icons.waving_hand_rounded,
            tr(
              '서로 인사하면 대화방이 열려요',
              'A chat opens when you both say hi',
              ja: 'お互いにあいさつするとチャットが開きます',
              zh: '互相打招呼后才会开启聊天',
              tw: '互相打招呼後才會開啟聊天',
            ),
            tr(
              '한쪽만 인사해서는 메시지를 보낼 수 없어요',
              "You can't send messages if only one of you has said hi",
              ja: '片方だけのあいさつではメッセージを送れません',
              zh: '只有一方打招呼时无法发送消息',
              tw: '只有一方打招呼時無法傳送訊息',
            ),
          ),
          (
            Icons.shield_outlined,
            tr(
              '만 18세 이상만 쓸 수 있어요',
              'For ages 18 and over only',
              ja: '18歳以上の方のみ利用できます',
              zh: '仅限年满18周岁的用户使用',
              tw: '僅限年滿18歲的使用者使用',
            ),
            tr(
              '18세 미만에게는 이 메뉴가 보이지 않아요',
              "This menu isn't shown to anyone under 18",
              ja: '18歳未満の方にはこのメニューは表示されません',
              zh: '未满18周岁的用户看不到此菜单',
              tw: '未滿18歲的使用者看不到此選單',
            ),
          ),
          (
            Icons.verified_user_outlined,
            tr(
              '사진인증으로 본인 사진을 확인해요',
              'Photo verification confirms the photo is really you',
              ja: '写真認証で本人の写真かを確認します',
              zh: '通过照片认证确认是本人照片',
              tw: '透過照片認證確認是本人照片',
            ),
            tr(
              '셀카 두 장으로 자동 확인, 사진은 저장하지 않아요',
              'Checked automatically with two selfies; the photos are not stored',
              ja: 'セルフィー2枚で自動確認、写真は保存しません',
              zh: '用两张自拍自动确认，照片不会保存',
              tw: '用兩張自拍自動確認，照片不會儲存',
            ),
          ),
          (
            Icons.flag_outlined,
            tr(
              '신고·차단은 어디서나 두 번이면 돼요',
              'Report or block from anywhere in two taps',
              ja: '通報・ブロックはどこからでも2タップ',
              zh: '随时随地点两下即可举报或拉黑',
              tw: '隨時隨地點兩下即可檢舉或封鎖',
            ),
            tr(
              '대화는 신고 확인을 위해 30일 동안 보관돼요',
              'Chats are kept for 30 days so reports can be checked',
              ja: '会話は通報の確認のため30日間保管されます',
              zh: '为核实举报，聊天记录会保存30天',
              tw: '為查證檢舉，聊天記錄會保存30天',
            ),
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.tealSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: AppColors.tealDeep),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        if (people.offline)
          GhostButton(
            label: tr(
              '연결하지 못했어요 — 다시 시도',
              "Couldn't connect — try again",
              ja: '接続できませんでした — 再試行',
              zh: '连接失败 — 重试',
              tw: '連線失敗 — 重試',
            ),
            onTap: () => people.init(),
          )
        else
          GradientButton(
            label: tr(
              '프로필 만들기',
              'Create profile',
              ja: 'プロフィールを作成',
              zh: '创建个人资料',
              tw: '建立個人檔案',
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
            ),
          ),
        const SizedBox(height: 10),
        // 프로필 없이도 지도는 본다(2026-12-19 사용자 "프로필안만들어도 지도는 보이게").
        GhostButton(
          label: tr('지도 먼저 보기', 'Look at the map first', ja: '先に地図を見る', zh: '先看看地图', tw: '先看看地圖'),
          height: 48,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Scaffold(
                backgroundColor: AppColors.bg,
                appBar: AppBar(
                  backgroundColor: AppColors.bg,
                  surfaceTintColor: Colors.transparent,
                  title: Text(tr('지도', 'Map', ja: '地図', zh: '地图', tw: '地圖'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ),
                body: const PeopleMapView(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SafetyScreen()),
            ),
            child: Text(
              tr(
                '이용 규칙 보기',
                'View the rules',
                ja: '利用ルールを見る',
                zh: '查看使用规则',
                tw: '查看使用規則',
              ),
              style: const TextStyle(color: AppColors.inkSoft),
            ),
          ),
        ),
      ],
    );
  }

  // ---- 프로필이 있을 때 ------------------------------------------------------
  Widget _hub() {
    final me = people.me!;
    final modes = <(String, String)>[
      ('find', tr('찾기', 'Find', ja: '探す', zh: '查找', tw: '尋找')),
      if (!me.minor) ('map', tr('지도', 'Map', ja: '地図', zh: '地图', tw: '地圖')),
      (
        'likes',
        people.likesMe > 0
            ? tr(
                '받은 인사 ${people.likesMe}',
                'Hellos ${people.likesMe}',
                ja: 'もらったあいさつ ${people.likesMe}',
                zh: '收到的招呼 ${people.likesMe}',
                tw: '收到的招呼 ${people.likesMe}',
                /*L10N*/ x: {
                  'ar': 'التحيات ${people.likesMe}',
                  'de': 'Grüße ${people.likesMe}',
                  'el': 'Χαιρετισμοί ${people.likesMe}',
                  'es': 'Saludos ${people.likesMe}',
                  'fa': 'سلام‌ها ${people.likesMe}',
                  'fil': 'Mga hi ${people.likesMe}',
                  'fr': 'Bonjours ${people.likesMe}',
                  'hi': 'मिले हेलो ${people.likesMe}',
                  'hu': 'Köszönések: ${people.likesMe}',
                  'id': 'Sapaan ${people.likesMe}',
                  'it': 'Saluti ${people.likesMe}',
                  'pl': 'Powitania ${people.likesMe}',
                  'pt': 'Ois recebidos ${people.likesMe}',
                  'ru': 'Приветы ${people.likesMe}',
                  'th': 'คำทักทายที่ได้รับ ${people.likesMe}',
                  'tr': 'Selamlar ${people.likesMe}',
                  'vi': 'Lời chào ${people.likesMe}',
                  'kk': 'Сәлемдер ${people.likesMe}',
                  'km': 'ការសួស្ដី ${people.likesMe}',
                  'lo': 'ຄຳທັກທາຍ ${people.likesMe}',
                  'mn': 'Мэндчилгээ ${people.likesMe}',
                  'ms': 'Sapaan ${people.likesMe}',
                  'my': 'နှုတ်ဆက်မှုများ ${people.likesMe}',
                  'nl': 'Groeten ${people.likesMe}',
                  'uz': 'Salomlar ${people.likesMe}',
                } /*END*/,
              )
            : tr('받은 인사', 'Hellos', ja: 'もらったあいさつ', zh: '收到的招呼', tw: '收到的招呼'),
      ),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 8, 2),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr(
                    '언어 친구',
                    'Language partners',
                    ja: '言語パートナー',
                    zh: '语伴',
                    tw: '語伴',
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (me.minor)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Tag(
                    text: tr(
                      '청소년 구역',
                      'Teen zone',
                      ja: 'ティーンゾーン',
                      zh: '青少年专区',
                      tw: '青少年專區',
                    ),
                    color: AppColors.indigo,
                  ),
                ),
              if (people.hellosLeft >= 0)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Tag(
                    text: tr(
                      '오늘 인사 ${people.hellosLeft}/${people.hellosPerDay}',
                      'Hellos today ${people.hellosLeft}/${people.hellosPerDay}',
                      ja: '今日のあいさつ ${people.hellosLeft}/${people.hellosPerDay}',
                      zh: '今日招呼 ${people.hellosLeft}/${people.hellosPerDay}',
                      tw: '今日招呼 ${people.hellosLeft}/${people.hellosPerDay}',
                      /*L10N*/ x: {
                        'ar':
                            'تحيات اليوم ${people.hellosLeft}/${people.hellosPerDay}',
                        'de':
                            'Grüße heute ${people.hellosLeft}/${people.hellosPerDay}',
                        'el':
                            'Χαιρετισμοί σήμερα ${people.hellosLeft}/${people.hellosPerDay}',
                        'es':
                            'Saludos de hoy ${people.hellosLeft}/${people.hellosPerDay}',
                        'fa':
                            'سلام‌های امروز ${people.hellosLeft}/${people.hellosPerDay}',
                        'fil':
                            'Mga hi ngayong araw ${people.hellosLeft}/${people.hellosPerDay}',
                        'fr':
                            'Bonjours aujourd’hui ${people.hellosLeft}/${people.hellosPerDay}',
                        'hi':
                            'आज के हेलो ${people.hellosLeft}/${people.hellosPerDay}',
                        'hu':
                            'Mai köszönések: ${people.hellosLeft}/${people.hellosPerDay}',
                        'id':
                            'Sapaan hari ini ${people.hellosLeft}/${people.hellosPerDay}',
                        'it':
                            'Saluti di oggi ${people.hellosLeft}/${people.hellosPerDay}',
                        'pl':
                            'Powitania dzisiaj ${people.hellosLeft}/${people.hellosPerDay}',
                        'pt':
                            'Ois de hoje ${people.hellosLeft}/${people.hellosPerDay}',
                        'ru':
                            'Приветы сегодня ${people.hellosLeft}/${people.hellosPerDay}',
                        'th':
                            'ทักทายวันนี้ ${people.hellosLeft}/${people.hellosPerDay}',
                        'tr':
                            'Bugünkü selamlar ${people.hellosLeft}/${people.hellosPerDay}',
                        'vi':
                            'Lời chào hôm nay ${people.hellosLeft}/${people.hellosPerDay}',
                        'kk':
                            'Бүгінгі сәлемдер ${people.hellosLeft}/${people.hellosPerDay}',
                        'km':
                            'សួស្ដីថ្ងៃនេះ ${people.hellosLeft}/${people.hellosPerDay}',
                        'lo':
                            'ທັກທາຍມື້ນີ້ ${people.hellosLeft}/${people.hellosPerDay}',
                        'mn':
                            'Өнөөдрийн мэндчилгээ ${people.hellosLeft}/${people.hellosPerDay}',
                        'ms':
                            'Sapaan hari ini ${people.hellosLeft}/${people.hellosPerDay}',
                        'my':
                            'ဒီနေ့ နှုတ်ဆက်မှု ${people.hellosLeft}/${people.hellosPerDay}',
                        'nl':
                            'Groeten vandaag ${people.hellosLeft}/${people.hellosPerDay}',
                        'uz':
                            'Bugungi salomlar ${people.hellosLeft}/${people.hellosPerDay}',
                      } /*END*/,
                    ),
                    color: people.hellosLeft == 0
                        ? AppColors.coral
                        : AppColors.inkSoft,
                  ),
                ),
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
                ),
                icon: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.ink,
                  size: 22,
                ),
              ),
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SafetyScreen()),
                ),
                icon: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.ink,
                  size: 21,
                ),
              ),
            ],
          ),
        ),
        if (me.status != 'active')
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.coralSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              me.status == 'banned'
                  ? tr(
                      '이용이 정지된 계정이에요.',
                      'This account has been banned.',
                      ja: 'このアカウントは利用停止になっています。',
                      zh: '该账号已被封禁。',
                      tw: '此帳號已被停權。',
                    )
                  : me.status == 'suspended'
                  ? tr(
                      '이용이 잠시 멈춰 있어요. 기간이 끝나면 다시 쓸 수 있습니다.',
                      'Your access is paused for now. You can use it again when the period ends.',
                      ja: '利用が一時停止されています。期間が終わるとまた使えます。',
                      zh: '你的使用已被暂停，期限结束后可恢复使用。',
                      tw: '你的使用已被暫停，期限結束後可恢復使用。',
                    )
                  : tr(
                      '신고가 접수되어 운영자가 확인하는 동안 다른 사람에게 보이지 않아요.',
                      "A report was filed, so you're hidden from others while our team reviews it.",
                      ja: '通報があったため、運営が確認している間は他の人に表示されません。',
                      zh: '收到举报，运营人员核实期间，其他人看不到你。',
                      tw: '收到檢舉，營運人員查證期間，其他人看不到你。',
                    ),
              style: const TextStyle(fontSize: 13, color: AppColors.coralDeep),
            ),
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
                  child: PillChip(
                    label: m.$2,
                    selected: _mode == m.$1,
                    dense: true,
                    accent: AppColors.ink,
                    onTap: () => _setMode(m.$1),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: switch (_mode) {
            'map' =>
              (me.hasLoc && me.showMap) || !_mapNeedsLoc ? PeopleMapView(onNeedsLocation: () => setState(() => _mapNeedsLoc = true)) : _locationOff(),
            'likes' => _likesView(),
            _ => _findView(),
          },
        ),
      ],
    );
  }

  Widget _empty(IconData icon, String title, String sub, {Widget? action}) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: AppColors.inkFaint),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                sub,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: AppColors.inkSoft,
                ),
              ),
              if (action != null) ...[const SizedBox(height: 16), action],
            ],
          ),
        ),
      );

  // ---- 찾기(목록) -------------------------------------------------------------
  Widget _findView() {
    final me = people.me!;
    final needPhoto = !me.minor && me.photos.isEmpty;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(
            children: [
              Tappable(
                onTap: _openFilters,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: people.filters.any
                        ? AppColors.tealSoft
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: people.filters.any
                          ? AppColors.teal
                          : AppColors.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: people.filters.any
                            ? AppColors.tealDeep
                            : AppColors.inkSoft,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        people.filters.any
                            ? tr(
                                '필터 적용 중',
                                'Filters on',
                                ja: 'フィルター適用中',
                                zh: '筛选中',
                                tw: '篩選中',
                              )
                            : tr(
                                '필터',
                                'Filters',
                                ja: 'フィルター',
                                zh: '筛选',
                                tw: '篩選',
                              ),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: people.filters.any
                              ? AppColors.tealDeep
                              : AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (needPhoto ||
                  (people.verifyRequired && !me.minor && !me.verified))
                Flexible(
                  child: Tappable(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ProfileEditScreen(),
                      ),
                    ),
                    child: Text(
                      needPhoto
                          ? tr(
                              '사진을 올리면 더 많이 인사받아요 ›',
                              'Add a photo to get more hellos ›',
                              ja: '写真を載せるとあいさつが増えます ›',
                              zh: '上传照片能收到更多招呼 ›',
                              tw: '上傳照片能收到更多招呼 ›',
                            )
                          : tr(
                              '사진인증을 해야 남에게 보여요 ›',
                              'Verify your photo to be shown to others ›',
                              ja: '写真認証をすると他の人に表示されます ›',
                              zh: '完成照片认证后才会展示给他人 ›',
                              tw: '完成照片認證後才會顯示給他人 ›',
                            ),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.coral,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _deck == null
              ? const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppColors.teal,
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDeck,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    children: [
                      if (_deck!.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 22),
                          child: Column(
                            children: [
                              Text(
                                tr(
                                  '지금은 더 볼 사람이 없어요',
                                  'No one else to show right now',
                                  ja: '今は表示できる人がいません',
                                  zh: '暂时没有更多的人了',
                                  tw: '暫時沒有更多的人了',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                people.filters.any
                                    ? tr(
                                        '필터를 넓혀 보세요.',
                                        'Try widening your filters.',
                                        ja: 'フィルターを広げてみてください。',
                                        zh: '试试放宽筛选条件。',
                                        tw: '試試放寬篩選條件。',
                                      )
                                    : tr(
                                        '새 언어 친구가 오면 여기에 보여요.',
                                        'New language partners will show up here.',
                                        ja: '新しい言語パートナーが来るとここに表示されます。',
                                        zh: '有新语伴加入时会显示在这里。',
                                        tw: '有新語伴加入時會顯示在這裡。',
                                      ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.inkSoft,
                                ),
                              ),
                              const SizedBox(height: 10),
                              GhostButton(
                                label: tr(
                                  '다시 찾기',
                                  'Search again',
                                  ja: 'もう一度探す',
                                  zh: '重新查找',
                                  tw: '重新尋找',
                                ),
                                height: 40,
                                onTap: _loadDeck,
                              ),
                            ],
                          ),
                        ),
                      for (var i = 0; i < _deck!.length; i++) ...[
                        if (i > 0)
                          Divider(height: 1, color: AppColors.lineSoft),
                        PersonRow(person: _deck![i], onChanged: _loadDeck),
                      ],
                      // 언어 친구 아래: 코치와 수업(AI) — 2026-12-19 사용자 "코치와수업은 언어친구 밑으로"
                      if (_coaches.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Text(
                          tr(
                            '코치와 수업',
                            'Lessons with a coach',
                            ja: 'コーチとレッスン',
                            zh: '跟教练上课',
                            tw: '跟教練上課',
                          ),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr(
                            'AI 코치 · 문제를 풀고 바로 교정받아요',
                            'AI coaches · Answer questions and get corrected right away',
                            ja: 'AIコーチ · 問題を解いて、すぐに添削してもらえます',
                            zh: 'AI 教练 · 做题并立即获得纠正',
                            tw: 'AI 教練 · 做題並立即獲得糾正',
                          ),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.inkSoft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final b in _coaches)
                          Tappable(
                            onTap: () =>
                                openScreen(context, (_) => botChatRoom(b)),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Row(
                                children: [
                                  BotAvatar(botId: b.id, size: 52),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          b.name,
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          b.job,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.teal,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          b.intro,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.inkSoft,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.inkFaint,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          Widget lang(String label, String value, ValueChanged<String> on) =>
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(label, style: const TextStyle(fontSize: 14.5)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (value.isNotEmpty)
                      LangFlag(lang: value, size: 18, ring: false),
                    const SizedBox(width: 6),
                    Text(
                      value.isEmpty
                          ? tr('모두', 'Any', ja: 'すべて', zh: '不限', tw: '不限')
                          : Language.byCode(value).native,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (value.isNotEmpty)
                      IconButton(
                        onPressed: () => set(() => on('')),
                        icon: const Icon(Icons.close_rounded, size: 16),
                      ),
                  ],
                ),
                onTap: () async {
                  final c = await pickLanguage(ctx, title: label);
                  if (c != null) set(() => on(c));
                },
              );
          Widget proRow(Widget child) => people.isPro
              ? child
              : GestureDetector(
                  onTap: () => showUpgradeSheet(
                    ctx,
                    trigger: tr(
                      '도시·나이·원어민만·인증된 사람만 필터는 chatlish+ 기능이에요',
                      'City, age, native-speakers-only and verified-only filters are chatlish+ features',
                      ja: '都市・年齢・ネイティブのみ・認証済みのみのフィルターはchatlish+機能です',
                      zh: '城市、年龄、仅母语者、仅已认证用户的筛选是 chatlish+ 功能',
                      tw: '城市、年齡、僅母語者、僅已認證使用者的篩選是 chatlish+ 功能',
                    ),
                  ),
                  child: AbsorbPointer(
                    child: Opacity(opacity: 0.45, child: child),
                  ),
                );
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              16 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('필터', 'Filters', ja: 'フィルター', zh: '筛选', tw: '篩選'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  lang(
                    tr(
                      '상대의 모국어',
                      'Their native language',
                      ja: '相手の母語',
                      zh: '对方的母语',
                      tw: '對方的母語',
                    ),
                    f.native,
                    (v) => f.native = v,
                  ),
                  lang(
                    tr(
                      '상대가 배우는 언어',
                      "Language they're learning",
                      ja: '相手が学んでいる言語',
                      zh: '对方在学的语言',
                      tw: '對方在學的語言',
                    ),
                    f.learning,
                    (v) => f.learning = v,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      '상대의 수준',
                      'Their level',
                      ja: '相手のレベル',
                      zh: '对方的水平',
                      tw: '對方的程度',
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final lv in const ['', 'A1', 'A2', 'B1', 'B2', 'C1'])
                        PillChip(
                          label: lv.isEmpty
                              ? tr('모두', 'Any', ja: 'すべて', zh: '不限', tw: '不限')
                              : lv,
                          selected: f.level == lv,
                          dense: true,
                          accent: AppColors.teal,
                          onTap: () => set(() => f.level = lv),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<String>(
                    value: f.country,
                    isExpanded: true,
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(
                          tr(
                            '나라: 모두',
                            'Country: Any',
                            ja: '国: すべて',
                            zh: '国家：不限',
                            tw: '國家：不限',
                          ),
                        ),
                      ),
                      for (final c in countries)
                        DropdownMenuItem(value: c.$1, child: Text(c.$2)),
                    ],
                    onChanged: (v) => set(() => f.country = v ?? ''),
                  ),
                  if (!minor) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Text(
                          tr(
                            'chatlish+ 필터',
                            'chatlish+ filters',
                            ja: 'chatlish+フィルター',
                            zh: 'chatlish+ 筛选',
                            tw: 'chatlish+ 篩選',
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.coral,
                          ),
                        ),
                        if (!people.isPro)
                          const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.lock_rounded,
                              size: 14,
                              color: AppColors.coral,
                            ),
                          ),
                      ],
                    ),
                    proRow(
                      Column(
                        children: [
                          TextField(
                            controller: city,
                            decoration: InputDecoration(
                              labelText: tr(
                                '도시(예: Tokyo)',
                                'City (e.g. Tokyo)',
                                ja: '都市（例: Tokyo）',
                                zh: '城市（如 Tokyo）',
                                tw: '城市（如 Tokyo）',
                              ),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Text(
                                tr(
                                  '나이 ${f.ageMin}~${f.ageMax >= 99 ? '제한 없음' : f.ageMax}',
                                  'Age ${f.ageMin}–${f.ageMax >= 99 ? 'no limit' : f.ageMax}',
                                  ja: '年齢 ${f.ageMin}〜${f.ageMax >= 99 ? '上限なし' : f.ageMax}',
                                  zh: '年龄 ${f.ageMin}~${f.ageMax >= 99 ? '不限' : f.ageMax}',
                                  tw: '年齡 ${f.ageMin}~${f.ageMax >= 99 ? '不限' : f.ageMax}',
                                ),
                                style: const TextStyle(fontSize: 13.5),
                              ),
                              Expanded(
                                child: RangeSlider(
                                  min: 18,
                                  max: 70,
                                  divisions: 52,
                                  activeColor: AppColors.teal,
                                  values: RangeValues(
                                    f.ageMin.toDouble(),
                                    (f.ageMax >= 99 ? 70 : f.ageMax).toDouble(),
                                  ),
                                  onChanged: (v) => set(() {
                                    f.ageMin = v.start.round();
                                    f.ageMax = v.end.round() >= 70
                                        ? 99
                                        : v.end.round();
                                  }),
                                ),
                              ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeThumbColor: AppColors.teal,
                            title: Text(
                              tr(
                                '내가 배우는 언어의 원어민만',
                                "Only native speakers of the language I'm learning",
                                ja: '学んでいる言語のネイティブのみ',
                                zh: '仅限我所学语言的母语者',
                                tw: '僅限我所學語言的母語者',
                              ),
                            ),
                            value: f.nativeOnly,
                            onChanged: (v) => set(() => f.nativeOnly = v),
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            activeThumbColor: AppColors.teal,
                            title: Text(
                              tr(
                                '사진인증된 사람만',
                                'Photo-verified people only',
                                ja: '写真認証済みの人のみ',
                                zh: '仅限已通过照片认证的人',
                                tw: '僅限已通過照片認證的人',
                              ),
                            ),
                            value: f.verifiedOnly,
                            onChanged: (v) => set(() => f.verifiedOnly = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  GradientButton(
                    label: tr('적용', 'Apply', ja: '適用', zh: '应用', tw: '套用'),
                    onTap: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          );
        },
      ),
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
    tr(
      '위치가 꺼져 있어요',
      'Location is off',
      ja: '位置情報がオフです',
      zh: '位置已关闭',
      tw: '位置已關閉',
    ),
    tr(
      '위치를 켠 사람끼리만 지도를 볼 수 있어요.\n정확한 좌표가 아니라 약 1km 칸 번호만 서버에 둡니다.',
      'Only people who have turned on location can see the map.\nWe keep only an approx. 1 km grid cell number on the server, not your exact coordinates.',
      ja: '位置情報をオンにした人同士だけが地図を見られます。\n正確な座標ではなく、約1km四方のマス番号だけをサーバーに保存します。',
      zh: '只有开启位置的人之间才能查看地图。\n服务器只保存约1公里网格的编号，不保存精确坐标。',
      tw: '只有開啟位置的人之間才能查看地圖。\n伺服器只保存約1公里網格的編號，不保存精確座標。',
    ),
    action: GradientButton(
      label: tr(
        '내 위치 켜기',
        'Turn on my location',
        ja: '位置情報をオンにする',
        zh: '开启我的位置',
        tw: '開啟我的位置',
      ),
      height: 46,
      onTap: () async {
        final r = await people.updateLocation();
        if (!mounted) return;
        if (r == 'ok') {
          setState(() {});
        } else {
          toast(context, switch (r) {
            'denied' => tr(
              '위치 권한이 꺼져 있어요 — 설정에서 허용해 주세요',
              'Location permission is off — please allow it in Settings',
              ja: '位置情報の許可がオフです — 設定で許可してください',
              zh: '位置权限已关闭 — 请在设置中允许',
              tw: '位置權限已關閉 — 請在設定中允許',
            ),
            'off' => tr(
              '폰의 위치 기능이 꺼져 있어요',
              "Your phone's location services are off",
              ja: '端末の位置情報サービスがオフです',
              zh: '手机的定位服务已关闭',
              tw: '手機的定位服務已關閉',
            ),
            _ => tr(
              '위치를 읽지 못했어요',
              "Couldn't get your location",
              ja: '位置情報を取得できませんでした',
              zh: '无法获取位置',
              tw: '無法取得位置',
            ),
          });
        }
      },
    ),
  );

  // ---- 받은 인사 -------------------------------------------------------------
  Widget _likesView() {
    final l = _likes;
    if (l == null)
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: AppColors.teal,
        ),
      );
    if (l.$1 == 0) {
      return _empty(
        Icons.waving_hand_outlined,
        tr(
          '아직 받은 인사가 없어요',
          'No hellos yet',
          ja: 'まだあいさつは届いていません',
          zh: '还没有收到招呼',
          tw: '還沒有收到招呼',
        ),
        tr(
          '프로필을 채우고 먼저 인사해 보세요.',
          'Fill in your profile and say hi first.',
          ja: 'プロフィールを充実させて、先にあいさつしてみましょう。',
          zh: '完善个人资料，先主动打个招呼吧。',
          tw: '完善個人檔案，先主動打個招呼吧。',
        ),
      );
    }
    if (l.$2 == null) {
      return _empty(
        Icons.waving_hand_rounded,
        tr(
          '${l.$1}명이 나에게 인사했어요',
          '${l.$1 == 1 ? '1 person' : '${l.$1} people'} said hi to you',
          ja: '${l.$1}人があなたにあいさつしました',
          zh: '有${l.$1}人向你打了招呼',
          tw: '有${l.$1}人向你打了招呼',
        ),
        people.me!.minor
            ? tr(
                '찾기에서 만나 서로 인사하면 대화방이 열려요.',
                'When you meet in Find and both say hi, a chat opens.',
                ja: '「探す」で出会ってお互いにあいさつするとチャットが開きます。',
                zh: '在“查找”中遇到并互相打招呼后，就会开启聊天。',
                tw: '在「尋找」中遇到並互相打招呼後，就會開啟聊天。',
              )
            : tr(
                '누가 인사했는지 보는 것은 chatlish+ 기능이에요.\n찾기에서 만나 서로 인사하면 대화방이 열려요.',
                'Seeing who said hi is a chatlish+ feature.\nWhen you meet in Find and both say hi, a chat opens.',
                ja: '誰があいさつしたかを見るのはchatlish+機能です。\n「探す」で出会ってお互いにあいさつするとチャットが開きます。',
                zh: '查看是谁打了招呼是 chatlish+ 功能。\n在“查找”中遇到并互相打招呼后，就会开启聊天。',
                tw: '查看是誰打了招呼是 chatlish+ 功能。\n在「尋找」中遇到並互相打招呼後，就會開啟聊天。',
              ),
        action: people.me!.minor
            ? null
            : GradientButton(
                label: tr(
                  'chatlish+ 로 모두 보기',
                  'See all with chatlish+',
                  ja: 'chatlish+ですべて見る',
                  zh: '用 chatlish+ 查看全部',
                  tw: '用 chatlish+ 查看全部',
                ),
                height: 46,
                onTap: () => showUpgradeSheet(
                  context,
                  trigger: tr(
                    '나에게 인사한 사람 보기는 chatlish+ 기능이에요',
                    'Seeing who said hi to you is a chatlish+ feature',
                    ja: '自分にあいさつした人を見るのはchatlish+機能です',
                    zh: '查看向你打招呼的人是 chatlish+ 功能',
                    tw: '查看向你打招呼的人是 chatlish+ 功能',
                  ),
                ),
              ),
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
