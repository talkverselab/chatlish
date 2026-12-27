import 'package:flutter/material.dart';

import '../../data/persona_tags.dart';
import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/people_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'people_chat_screen.dart';
import 'exchange_strings.dart';
import 'profile_edit_screen.dart';

/// 아바타 24개 — 미성년 구역은 얼굴 사진 대신 이것만 쓴다. 성인도 사진이 없으면 이것.
const avatarIcons = <IconData>[
  Icons.pets_rounded, Icons.local_florist_rounded, Icons.music_note_rounded, Icons.sports_soccer_rounded,
  Icons.auto_stories_rounded, Icons.flight_rounded, Icons.palette_rounded, Icons.restaurant_rounded,
  Icons.videogame_asset_rounded, Icons.camera_alt_rounded, Icons.directions_bike_rounded, Icons.coffee_rounded,
  Icons.star_rounded, Icons.wb_sunny_rounded, Icons.nightlight_round, Icons.landscape_rounded,
  Icons.sailing_rounded, Icons.headphones_rounded, Icons.code_rounded, Icons.movie_rounded,
  Icons.spa_rounded, Icons.rocket_launch_rounded, Icons.icecream_rounded, Icons.forest_rounded,
];
const _avatarColors = <Color>[
  Color(0xFF11B5A6), Color(0xFFFF4D6D), Color(0xFF5B5BF0), Color(0xFFF5A623), Color(0xFF6C4DF2), Color(0xFF30B0C7),
];

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({super.key, required this.index, this.size = 52});
  final int index;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = _avatarColors[index % _avatarColors.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.16), shape: BoxShape.circle),
      child: Icon(avatarIcons[index % avatarIcons.length], color: c, size: size * 0.5),
    );
  }
}

/// 사진(성인) 또는 아바타. 사진은 계정 헤더를 실어 받아 온다(공개 주소 없음).
class PersonPhoto extends StatelessWidget {
  const PersonPhoto({super.key, required this.person, this.size = 52, this.index = 0, this.square = false});
  final Person person;
  final double size;
  final int index;
  final bool square;
  @override
  Widget build(BuildContext context) {
    if (person.photos.isEmpty || person.minor) {
      return square
          ? Container(
              color: AppColors.surfaceAlt, alignment: Alignment.center, child: AvatarBadge(index: person.avatar, size: 120))
          : AvatarBadge(index: person.avatar, size: size);
    }
    final img = Image.network(
      people.photoUrl(person.photos[index.clamp(0, person.photos.length - 1)]),
      headers: people.photoHeaders,
      fit: BoxFit.cover,
      width: square ? double.infinity : size,
      height: square ? double.infinity : size,
      errorBuilder: (_, _, _) => square
          ? Container(color: AppColors.surfaceAlt, alignment: Alignment.center, child: AvatarBadge(index: person.avatar, size: 120))
          : AvatarBadge(index: person.avatar, size: size),
    );
    return square ? img : ClipOval(child: img);
  }
}

class LangPair extends StatelessWidget {
  const LangPair({super.key, required this.person, this.size = 16, this.onDark = false});
  final Person person;
  final double size;
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: size * 0.8, fontWeight: FontWeight.w700, color: onDark ? Colors.white : AppColors.inkSoft);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      LangFlag(lang: person.native, size: size, ring: false),
      const SizedBox(width: 4),
      Text(Language.byCode(person.native).native, style: style),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Icon(Icons.arrow_forward_rounded, size: size * 0.8, color: onDark ? Colors.white70 : AppColors.inkFaint),
      ),
      LangFlag(lang: person.learning, size: size, ring: false),
      const SizedBox(width: 4),
      Text('${Language.byCode(person.learning).native}${person.level.isEmpty ? '' : ' ${person.level}'}', style: style),
      if (person.learningMore.isNotEmpty) Text(' +${person.learningMore.length}', style: style),
    ]);
  }
}

class VerifiedMark extends StatelessWidget {
  const VerifiedMark({super.key, this.size = 16});
  final double size;
  @override
  Widget build(BuildContext context) => Icon(Icons.verified_rounded, size: size, color: AppColors.teal);
}

String activeLabel(String a) => switch (a) {
      'now' => tr('지금 활동 중', 'Active now', ja: 'オンライン中', zh: '当前在线', tw: '目前在線'),
      'today' => tr('오늘 활동', 'Active today', ja: '今日アクティブ', zh: '今天活跃', tw: '今天活躍'),
      _ => '',
    };

/// 목록 한 줄(찾기·받은 인사·지도 칸).
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.person, this.onChanged});
  final Person person;
  final VoidCallback? onChanged;
  @override
  Widget build(BuildContext context) {
    final sub = [
      if (person.distance.isNotEmpty) person.distance,
      if (person.place.isNotEmpty) person.place,
      if (activeLabel(person.active).isNotEmpty) activeLabel(person.active),
    ].join(' · ');
    return Tappable(
      scale: 0.99,
      onTap: () => showPersonSheet(context, person).then((_) => onChanged?.call()),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          PersonPhoto(person: person, size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(personTitle(person),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
                if (person.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedMark(size: 15)),
              ]),
              const SizedBox(height: 3),
              LangPair(person: person, size: 14),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(children: [
                  if (person.active == 'now')
                    Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: const BoxDecoration(color: Color(0xFF2DBE6C), shape: BoxShape.circle)),
                  Flexible(child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint))),
                ]),
              ],
              if (person.hello.isNotEmpty || (person.greetedMe && person.helloAt > 0)) ...[
                const SizedBox(height: 5),
                Text(person.hello.isEmpty ? EX.noLine : '“${person.hello}”',
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.35, color: AppColors.ink)),
              ] else if (person.interests.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(person.interests.take(3).map((t) => '#${PersonaTags.label(t)}').join('  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.coral)),
              ],
            ]),
          ),
          const SizedBox(width: 8),
          if (person.greeted)
            Tag(text: EX.helloSent, color: AppColors.inkFaint)
          else
            Tappable(
              onTap: () => sayHello(context, person).then((_) => onChanged?.call()),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: AppColors.brandSunset), borderRadius: BorderRadius.circular(18)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.waving_hand_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 5),
                  Text(person.greetedMe ? EX.reply : EX.hello, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 3)));
}

/// 인사하기 — 한도·매칭 처리까지. 매칭되면 방으로 갈지 묻는다. 반환 = 인사가 접수됐는지.
/// 이름 · 나이대 · 성별(2026-12-19 사용자 "나이대와 성별은 떠야" — 정확한 나이 대신 나이대).
String personTitle(Person p) {
  final band = p.age == null ? '' : () {
      final d = (p.age! ~/ 10) * 10;
      return tr('$d대', '${d}s', ja: '$d代', zh: '$d多岁', tw: '$d多歲', /*L10N*/ x: {'ar': 'في الـ${d}ات', 'de': '${d}er', 'el': 'Γύρω στα ${d}', 'es': '${d} y tantos', 'fa': '${d} و چند ساله', 'fil': '${d}s', 'fr': '${d} ans', 'hi': '${d}+ साल', 'hu': '${d}+ év', 'id': '${d}-an', 'it': 'sui ${d} anni', 'kk': '${d}+ жас', 'km': 'អាយុ ${d}+', 'lo': 'ອາຍຸ ${d}+', 'mn': '${d} гаруй нас', 'ms': '${d}-an', 'my': '${d} ကျော်', 'nl': '${d}+', 'pl': '${d}+', 'pt': '${d}+', 'ru': '${d} с лишним', 'th': 'อายุ ${d} กว่า', 'tr': '${d}\'li yaşlar', 'uz': '${d} yoshlarda', 'vi': 'Độ tuổi ${d}'} /*END*/);
    }();
  final sex = p.sex == 'F' ? fs('female') : p.sex == 'M' ? fs('male') : '';
  return [p.name, if (band.isNotEmpty) band, if (sex.isNotEmpty) sex].join(' · ');
}

final _helloBusy = <String>{};

/// 인사에 붙일 첫 문장을 받는다(취소 = null). 상대가 먼저 인사한 사람이면 그 글을 보여 주고 "답하기"가 된다.
Future<String?> _composeHello(BuildContext context, Person p) {
  final me = people.me;
  final reply = p.greetedMe;
  final c = TextEditingController();
  final starters = <String>[
    if (me != null && !reply) EX.starterLearn(Language.byCode(p.native).native),
    if (me != null && !reply && (p.learning == me.native || p.learningMore.contains(me.native))) EX.starterTeach(Language.byCode(me.native).native),
  ];
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            PersonPhoto(person: p, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(reply ? EX.replyTo(p.name) : EX.helloTo(p.name),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 2),
                LangPair(person: p, size: 13),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          if (reply)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
              child: Text(p.hello.isEmpty ? EX.noLine : p.hello, style: const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.ink)),
            ),
          Text(reply ? EX.replySub : EX.helloSub, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.inkSoft)),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('hello_line'),
            controller: c,
            autofocus: true,
            maxLength: 200,
            minLines: 2,
            maxLines: 4,
            textInputAction: TextInputAction.newline,
            onChanged: (_) => set(() {}),
            decoration: InputDecoration(
              hintText: EX.helloHint,
              counterText: '',
              filled: true,
              fillColor: AppColors.surfaceAlt,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          if (starters.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final t in starters)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Tappable(
                  scale: 0.99,
                  onTap: () => set(() {
                    c.text = t;
                    c.selection = TextSelection.collapsed(offset: t.length);
                  }),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
                    child: Text(t, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
                  ),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Opacity(
            opacity: c.text.trim().length >= 2 ? 1 : 0.45,
            child: GradientButton(
              key: const ValueKey('hello_send'),
              label: reply ? EX.replySend : EX.helloSend,
              icon: Icons.waving_hand_rounded,
              height: 48,
              onTap: () {
                if (c.text.trim().length >= 2) Navigator.pop(ctx, c.text.trim());
              },
            ),
          ),
        ]),
      ),
    ),
  );
}

/// 사진인증을 해야 남에게 보이는 동안(서버 verifyRequired)에는 첫 인사 전에 사진·인증을 받는다 — 안 하면 보낸 인사가 상대에게 보이지 않는다.
Future<bool> _verifiedToGreet(BuildContext context) async {
  final me = people.me;
  if (me == null || me.minor || !people.verifyRequired || me.verified) return true;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.verified_user_outlined, size: 30, color: AppColors.teal),
        const SizedBox(height: 10),
        Text(EX.verifyFirstTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 6),
        Text(EX.verifyFirstSub, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
        const SizedBox(height: 16),
        GradientButton(
          label: EX.verifyFirstGo,
          height: 48,
          onTap: () {
            final nav = Navigator.of(ctx);
            nav.pop();
            nav.push(MaterialPageRoute(builder: (_) => const ProfileEditScreen()));
          },
        ),
      ]),
    ),
  );
  return false;
}

/// 인사하기 — 첫 문장 한 줄을 붙여 보낸다. 상대가 답하면 방이 열린다(2026-12-27, 전에는 글 없이 서로 인사해야 열렸다).
/// 상대가 먼저 인사한 사람이면 답하기가 되고, 보내면 바로 방이 열려 그 방으로 간다. 반환 = 인사가 접수됐는지.
Future<bool> sayHello(BuildContext from, Person p, {bool popFirst = false}) async {
  // 시트 안쪽 context 는 기다리는 동안 떨어질 수 있어(대화방이 안 열리던 원인) 내비게이터를 먼저 잡아 둔다.
  final nav = Navigator.of(from);
  final context = nav.context;
  // 2026-12-19: 단추를 두 번 누르면 인사가 두 번 돌아 시트 대신 아래 화면까지 닫혀 검은 화면에 창만 남았다
  // → 같은 사람에게 가는 인사는 하나만, 닫는 것은 pop 이 아니라 그 시트 route 만.
  if (!_helloBusy.add(p.id)) return false;
  final sheet = popFirst ? ModalRoute.of(from) : null;
  try {
    if (!await _verifiedToGreet(context)) return false;
    if (!nav.mounted) return false;
    final line = await _composeHello(context, p);
    if (line == null || !nav.mounted) return false;
    final matchId = await people.hello(p, text: line);
    if (!nav.mounted) return true;
    if (sheet != null && sheet.isActive) nav.removeRoute(sheet); // 프로필 시트를 먼저 닫는다 — 뒤에 닫으면 방금 연 대화방이 닫힌다
    if (matchId == null) {
      toast(context, EX.helloWaiting(p.name));
      return true;
    }
    final m = people.matchById(matchId);
    if (m != null) nav.push(MaterialPageRoute(builder: (_) => PeopleChatScreen(match: m)));
    return true;
  } on PeopleError catch (e) {
    if (!context.mounted) return false;
    if (e.limit == 'hello') {
      showUpgradeSheet(context, trigger: tr('무료는 하루 ${people.hellosPerDay}명에게 인사할 수 있어요 — chatlish+ 는 무제한이에요',
              'Free accounts can say hello to ${people.hellosPerDay} people a day — chatlish+ is unlimited',
              ja: '無料では1日${people.hellosPerDay}人まであいさつできます — chatlish+ は無制限です',
              zh: '免费版每天可以向 ${people.hellosPerDay} 人打招呼 — chatlish+ 不限次数',
              tw: '免費版每天可以向 ${people.hellosPerDay} 人打招呼 — chatlish+ 不限次數', /*L10N*/ x: {'ar': 'الحسابات المجانية تحيّي ${people.hellosPerDay} أشخاص يوميًا — chatlish+ غير محدود', 'de': 'Mit kostenlosem Konto kannst du ${people.hellosPerDay} Personen pro Tag Hallo sagen — mit chatlish+ unbegrenzt', 'el': 'Οι δωρεάν λογαριασμοί μπορούν να πουν γεια σε ${people.hellosPerDay} άτομα την ημέρα — στο chatlish+ απεριόριστα', 'es': 'Las cuentas gratis pueden saludar a ${people.hellosPerDay} personas al día — con chatlish+ es ilimitado', 'fa': 'حساب‌های رایگان روزی به ${people.hellosPerDay} نفر می‌توانند سلام کنند — در chatlish+ نامحدود است', 'fil': 'Sa free account, makakapag-hello ka sa ${people.hellosPerDay} tao kada araw — unlimited sa chatlish+', 'fr': 'Les comptes gratuits peuvent dire bonjour à ${people.hellosPerDay} personnes par jour — illimité avec chatlish+', 'hi': 'फ़्री अकाउंट दिन में ${people.hellosPerDay} लोगों को हेलो कह सकते हैं — chatlish+ में अनलिमिटेड', 'hu': 'Ingyenes fiókkal naponta ${people.hellosPerDay} embernek köszönhetsz — chatlish+ csomaggal korlátlanul', 'id': 'Akun gratis bisa menyapa ${people.hellosPerDay} orang per hari — chatlish+ tanpa batas', 'it': 'Con l\'account gratuito puoi salutare ${people.hellosPerDay} persone al giorno — con chatlish+ è illimitato', 'kk': 'Тегін аккаунтпен күніне ${people.hellosPerDay} адамға сәлем жолдауға болады — chatlish+ арқылы шектеусіз', 'km': 'គណនីឥតគិតថ្លៃអាចសួស្ដីបាន ${people.hellosPerDay} នាក់ក្នុងមួយថ្ងៃ — chatlish+ គ្មានដែនកំណត់', 'lo': 'ບັນຊີຟຣີທັກທາຍໄດ້ມື້ລະ ${people.hellosPerDay} ຄົນ — chatlish+ ບໍ່ຈຳກັດ', 'mn': 'Үнэгүй бүртгэлээр өдөрт ${people.hellosPerDay} хүнд мэндлэх боломжтой — chatlish+-д хязгааргүй', 'ms': 'Akaun percuma boleh menyapa ${people.hellosPerDay} orang sehari — chatlish+ tanpa had', 'my': 'အခမဲ့အကောင့်က တစ်ရက် ${people.hellosPerDay} ဦးကို နှုတ်ဆက်နိုင်ပါတယ် — chatlish+ က အကန့်အသတ်မရှိ', 'nl': 'Met een gratis account kun je ${people.hellosPerDay} mensen per dag hallo zeggen — met chatlish+ onbeperkt', 'pl': 'Na darmowym koncie możesz przywitać się z ${people.hellosPerDay} osobami dziennie — w chatlish+ bez limitu', 'pt': 'Contas grátis podem dizer oi para ${people.hellosPerDay} pessoas por dia — no chatlish+ é ilimitado', 'ru': 'В бесплатном аккаунте можно здороваться с ${people.hellosPerDay} людьми в день — с chatlish+ без ограничений', 'th': 'บัญชีฟรีทักทายได้วันละ ${people.hellosPerDay} คน — chatlish+ ไม่จำกัด', 'tr': 'Ücretsiz hesaplar günde ${people.hellosPerDay} kişiye selam verebilir — chatlish+\'da sınırsız', 'uz': 'Bepul hisobda kuniga ${people.hellosPerDay} kishiga salom berish mumkin — chatlish+ da cheksiz', 'vi': 'Tài khoản miễn phí có thể chào ${people.hellosPerDay} người mỗi ngày — chatlish+ không giới hạn'} /*END*/));
    } else {
      toast(context, e.message);
    }
    return false;
  } finally {
    _helloBusy.remove(p.id);
  }
}

/// 신고 사유 — 코드는 서버로 가는 값이라 그대로, 이름만 화면 언어로(tr 는 실행할 때 정해지므로 getter).
List<(String, String)> get reportReasons => [
      ('harassment', tr('괴롭힘·욕설', 'Harassment or abusive language', ja: '嫌がらせ・暴言', zh: '骚扰、辱骂', tw: '騷擾、辱罵')),
      ('sexual', tr('성적인 내용·요구', 'Sexual content or requests', ja: '性的な内容・要求', zh: '色情内容或要求', tw: '色情內容或要求')),
      ('minor', tr('미성년자 보호 문제', 'Child safety concern', ja: '未成年者保護に関する問題', zh: '未成年人保护问题', tw: '未成年人保護問題')),
      ('spam', tr('광고·사기·돈 요구', 'Ads, scams, or asking for money', ja: '広告・詐欺・金銭の要求', zh: '广告、诈骗、索要钱财', tw: '廣告、詐騙、索要金錢')),
      ('fake', tr('가짜 프로필·사진 도용', 'Fake profile or stolen photos', ja: '偽プロフィール・写真の盗用', zh: '虚假资料、盗用照片', tw: '假檔案、盜用照片')),
      ('dating', tr('언어 교환이 아닌 목적', 'Not here for language exchange', ja: '言語交換以外の目的', zh: '目的不是语言交换', tw: '目的不是語言交換')),
      ('other', tr('그 밖의 문제', 'Something else', ja: 'その他の問題', zh: '其他问题', tw: '其他問題')),
    ];

/// 신고 — 사유를 고르면 바로 접수되고 서로 차단된다. 반환 = 접수됐는지.
Future<bool> showReportSheet(BuildContext context, Person p, {String? matchId, List<int> msgIds = const []}) async {
  final detail = TextEditingController();
  String? reason;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('${p.name}님 신고', 'Report ${p.name}', ja: '${p.name}さんを通報', zh: '举报 ${p.name}', tw: '檢舉 ${p.name}', /*L10N*/ x: {'ar': 'الإبلاغ عن ${p.name}', 'de': '${p.name} melden', 'el': 'Καταγγελία: ${p.name}', 'es': 'Reportar a ${p.name}', 'fa': 'گزارش ${p.name}', 'fil': 'I-report si ${p.name}', 'fr': 'Signaler ${p.name}', 'hi': '${p.name} की रिपोर्ट करें', 'hu': 'Bejelentés: ${p.name}', 'id': 'Laporkan ${p.name}', 'it': 'Segnala ${p.name}', 'kk': 'Шағымдану: ${p.name}', 'km': 'រាយការណ៍ ${p.name}', 'lo': 'ລາຍງານ ${p.name}', 'mn': 'Мэдэгдэх: ${p.name}', 'ms': 'Laporkan ${p.name}', 'my': '${p.name} ကို တိုင်ကြားရန်', 'nl': '${p.name} melden', 'pl': 'Zgłoś: ${p.name}', 'pt': 'Denunciar ${p.name}', 'ru': 'Пожаловаться: ${p.name}', 'th': 'รายงาน ${p.name}', 'tr': '${p.name} adlı kişiyi şikâyet et', 'uz': '${p.name} ustidan shikoyat qilish', 'vi': 'Báo cáo ${p.name}'} /*END*/),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                tr('신고하면 서로 보이지 않게 되고, 운영자가 대화 기록을 확인합니다.',
                    'After you report, you no longer see each other, and our team reviews the chat history.',
                    ja: '通報するとお互いに表示されなくなり、運営者が会話の記録を確認します。',
                    zh: '举报后双方将不再看到彼此，运营人员会查看聊天记录。',
                    tw: '檢舉後雙方將不再看到彼此，營運人員會查看聊天紀錄。'),
                style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
            const SizedBox(height: 10),
            for (final r in reportReasons)
              Tappable(
                scale: 0.99,
                onTap: () => set(() => reason = r.$1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(children: [
                    Icon(reason == r.$1 ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        size: 20, color: reason == r.$1 ? AppColors.coral : AppColors.inkFaint),
                    const SizedBox(width: 10),
                    Text(r.$2, style: const TextStyle(fontSize: 14.5, color: AppColors.ink)),
                  ]),
                ),
              ),
            const SizedBox(height: 6),
            TextField(
              controller: detail,
              maxLength: 300,
              maxLines: 2,
              decoration: InputDecoration(
                  hintText: tr('덧붙일 말(선택)', 'Add details (optional)', ja: '補足（任意）', zh: '补充说明（选填）', tw: '補充說明（選填）'),
                  border: const OutlineInputBorder(),
                  isDense: true),
            ),
            GradientButton(
              label: tr('신고하기', 'Report', ja: '通報する', zh: '举报', tw: '檢舉'),
              enabled: reason != null,
              onTap: () => Navigator.pop(ctx, true),
            ),
          ]),
        ),
      ),
    ),
  );
  if (ok != true || reason == null) return false;
  try {
    await people.report(p.id, reason!, matchId: matchId, detail: detail.text.trim(), msgIds: msgIds);
    if (context.mounted) toast(
          context,
          tr('신고가 접수됐어요. 이 사람은 더 보이지 않습니다.', "Report received. You won't see this person anymore.",
              ja: '通報を受け付けました。この人は今後表示されません。', zh: '举报已受理。你将不会再看到此人。', tw: '檢舉已受理。你將不會再看到此人。'));
    return true;
  } on PeopleError catch (e) {
    if (context.mounted) toast(context, e.message);
    return false;
  }
}

Future<bool> confirmBlock(BuildContext context, Person p) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tr('${p.name}님을 차단할까요?', 'Block ${p.name}?', ja: '${p.name}さんをブロックしますか？', zh: '要屏蔽 ${p.name} 吗？', tw: '要封鎖 ${p.name} 嗎？', /*L10N*/ x: {'ar': 'حظر ${p.name}؟', 'de': '${p.name} blockieren?', 'el': 'Αποκλεισμός: ${p.name};', 'es': '¿Bloquear a ${p.name}?', 'fa': '${p.name} را مسدود می‌کنید؟', 'fil': 'I-block si ${p.name}?', 'fr': 'Bloquer ${p.name} ?', 'hi': '${p.name} को ब्लॉक करें?', 'hu': 'Letiltod őt: ${p.name}?', 'id': 'Blokir ${p.name}?', 'it': 'Bloccare ${p.name}?', 'kk': '${p.name} бұғатталсын ба?', 'km': 'ទប់ស្កាត់ ${p.name}?', 'lo': 'ບລັອກ ${p.name} ບໍ່?', 'mn': '${p.name}-г блоклох уу?', 'ms': 'Sekat ${p.name}?', 'my': '${p.name} ကို ပိတ်ဆို့မလား', 'nl': '${p.name} blokkeren?', 'pl': 'Zablokować: ${p.name}?', 'pt': 'Bloquear ${p.name}?', 'ru': 'Заблокировать: ${p.name}?', 'th': 'บล็อก ${p.name} ไหม', 'tr': '${p.name} engellensin mi?', 'uz': '${p.name} bloklansinmi?', 'vi': 'Chặn ${p.name}?'} /*END*/),
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      content: Text(tr('서로 보이지 않게 되고 대화방이 닫힙니다. 안전 센터에서 풀 수 있어요.',
          'You no longer see each other and the chat closes. You can unblock in the Safety center.',
          ja: 'お互いに表示されなくなり、チャットが閉じます。安全センターで解除できます。',
          zh: '双方将不再看到彼此，聊天也会关闭。可以在安全中心解除屏蔽。',
          tw: '雙方將不再看到彼此，聊天也會關閉。可以在安全中心解除封鎖。')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('차단', 'Block', ja: 'ブロック', zh: '屏蔽', tw: '封鎖'), style: const TextStyle(color: AppColors.danger))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await people.block(p.id);
    if (context.mounted) toast(context, tr('차단했어요', 'Blocked', ja: 'ブロックしました', zh: '已屏蔽', tw: '已封鎖'));
    return true;
  } on PeopleError catch (e) {
    if (context.mounted) toast(context, e.message);
    return false;
  }
}

/// 카드 상세 — 언어 교환 정보 우선. 반환: 'hello' | 'gone'(신고·차단) | null.
Future<String?> showPersonSheet(BuildContext context, Person p, {bool canHello = true}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.86,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          if (p.photos.isNotEmpty && !p.minor)
            SizedBox(
              height: 340,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: PageView(children: [
                  for (var i = 0; i < p.photos.length; i++) PersonPhoto(person: p, index: i, square: true),
                ]),
              ),
            )
          else
            Center(child: AvatarBadge(index: p.avatar, size: 120)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text.rich(
                  TextSpan(text: personTitle(p), children: [
                    if (p.verified)
                      const WidgetSpan(alignment: PlaceholderAlignment.middle, child: Padding(padding: EdgeInsets.only(left: 6), child: VerifiedMark(size: 20))),
                  ]),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded, color: AppColors.inkSoft),
              onSelected: (v) async {
                final done = v == 'report' ? await showReportSheet(ctx, p) : await confirmBlock(ctx, p);
                if (done && ctx.mounted) Navigator.pop(ctx, 'gone');
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'report', child: Text(tr('신고', 'Report', ja: '通報', zh: '举报', tw: '檢舉'))),
                PopupMenuItem(value: 'block', child: Text(tr('차단', 'Block', ja: 'ブロック', zh: '屏蔽', tw: '封鎖'))),
              ],
            ),
          ]),
          const SizedBox(height: 6),
          LangPair(person: p, size: 17),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (p.verified) Tag(text: tr('사진인증', 'Photo verified', ja: '写真認証', zh: '照片认证', tw: '照片認證'), color: AppColors.teal),
            if (p.minor) Tag(text: tr('청소년 구역', 'Teen zone', ja: '青少年ゾーン', zh: '青少年专区', tw: '青少年專區'), color: AppColors.indigo),
            if (p.place.isNotEmpty) Tag(text: p.place, color: AppColors.inkSoft),
            if (p.distance.isNotEmpty) Tag(text: p.distance, color: AppColors.inkSoft),
            if (activeLabel(p.active).isNotEmpty) Tag(text: activeLabel(p.active), color: AppColors.online),
            for (final f in p.fluent) Tag(
                  text: tr('${Language.byCode(f).native} 유창', 'Fluent in ${Language.byCode(f).native}',
                      ja: '${Language.byCode(f).native} 流暢', zh: '${Language.byCode(f).native} 流利', tw: '${Language.byCode(f).native} 流利', /*L10N*/ x: {'ar': 'طليق في ${Language.byCode(f).native}', 'de': 'Fließend in ${Language.byCode(f).native}', 'el': 'Άπταιστα: ${Language.byCode(f).native}', 'es': 'Fluido en ${Language.byCode(f).native}', 'fa': 'مسلط به ${Language.byCode(f).native}', 'fil': 'Fluent sa ${Language.byCode(f).native}', 'fr': 'Parle couramment ${Language.byCode(f).native}', 'hi': '${Language.byCode(f).native} में धाराप्रवाह', 'hu': 'Folyékonyan beszéli: ${Language.byCode(f).native}', 'id': 'Fasih ${Language.byCode(f).native}', 'it': 'Fluente in ${Language.byCode(f).native}', 'kk': 'Еркін сөйлейді: ${Language.byCode(f).native}', 'km': 'ស្ទាត់ ${Language.byCode(f).native}', 'lo': 'ເວົ້າ ${Language.byCode(f).native} ໄດ້ຄ່ອງ', 'mn': 'Чөлөөтэй: ${Language.byCode(f).native}', 'ms': 'Fasih dalam ${Language.byCode(f).native}', 'my': '${Language.byCode(f).native} ကျွမ်းကျင်', 'nl': 'Vloeiend in ${Language.byCode(f).native}', 'pl': 'Mówi płynnie: ${Language.byCode(f).native}', 'pt': 'Fluente em ${Language.byCode(f).native}', 'ru': 'Свободно: ${Language.byCode(f).native}', 'th': 'พูด${Language.byCode(f).native}ได้คล่อง', 'tr': '${Language.byCode(f).native} dilinde akıcı', 'uz': '${Language.byCode(f).native} tilida ravon', 'vi': 'Thành thạo ${Language.byCode(f).native}'} /*END*/),
                  color: AppColors.inkSoft),
          ]),
          if (p.bio.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(p.bio, style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.ink)),
          ],
          if (p.interests.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final i in p.interests) Tag(text: PersonaTags.label(i), color: AppColors.coral)]),
          ],
          const SizedBox(height: 20),
          if (canHello && !p.greeted)
            GradientButton(
              label: tr('인사하기', 'Say hello', ja: 'あいさつする', zh: '打招呼', tw: '打招呼'),
              icon: Icons.waving_hand_rounded,
              onTap: () async {
                await sayHello(ctx, p, popFirst: true);
              },
            )
          else if (p.greeted)
            Center(
                child: Text(
                    tr('이미 인사했어요 — 상대의 인사를 기다리는 중', 'You already said hello — waiting for them to say hello back',
                        ja: 'あいさつ済みです — 相手のあいさつを待っています', zh: '已打过招呼 — 正在等待对方回应', tw: '已打過招呼 — 正在等待對方回應'),
                    style: const TextStyle(fontSize: 13, color: AppColors.inkFaint))),
        ],
      ),
    ),
  );
}
