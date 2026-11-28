import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/people_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'people_chat_screen.dart';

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
    ]);
  }
}

class VerifiedMark extends StatelessWidget {
  const VerifiedMark({super.key, this.size = 16});
  final double size;
  @override
  Widget build(BuildContext context) => Icon(Icons.verified_rounded, size: size, color: AppColors.teal);
}

String activeLabel(String a) => switch (a) { 'now' => '지금 활동 중', 'today' => '오늘 활동', _ => '' };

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
                  child: Text(person.age == null ? person.name : '${person.name}, ${person.age}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
                if (person.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedMark(size: 15)),
              ]),
              const SizedBox(height: 3),
              LangPair(person: person, size: 14),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(sub, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
              ],
            ]),
          ),
          if (person.greeted) const Tag(text: '인사함', color: AppColors.inkFaint),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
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
Future<bool> sayHello(BuildContext context, Person p) async {
  try {
    final matchId = await people.hello(p);
    if (!context.mounted) return true;
    if (matchId == null) {
      toast(context, '${p.name}님에게 인사했어요 — 상대도 인사하면 대화방이 열려요');
      return true;
    }
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('${p.name}님과 언어 친구가 됐어요', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        content: const Text('서로 인사했어요. 대화방이 열렸습니다.\n처음 3일 동안은 전화번호·링크·메신저 아이디가 가려져요.',
            style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.inkSoft)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('나중에')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('대화 시작')),
        ],
      ),
    );
    if (go == true && context.mounted) {
      final m = people.matchById(matchId);
      if (m != null) Navigator.push(context, MaterialPageRoute(builder: (_) => PeopleChatScreen(match: m)));
    }
    return true;
  } on PeopleError catch (e) {
    if (!context.mounted) return false;
    if (e.limit == 'hello') {
      showUpgradeSheet(context, trigger: '무료는 하루 ${people.hellosPerDay}명에게 인사할 수 있어요 — Pro 는 무제한이에요');
    } else {
      toast(context, e.message);
    }
    return false;
  }
}

const reportReasons = <(String, String)>[
  ('harassment', '괴롭힘·욕설'),
  ('sexual', '성적인 내용·요구'),
  ('minor', '미성년자 보호 문제'),
  ('spam', '광고·사기·돈 요구'),
  ('fake', '가짜 프로필·사진 도용'),
  ('dating', '언어 교환이 아닌 목적'),
  ('other', '그 밖의 문제'),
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
            Text('${p.name}님 신고', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('신고하면 서로 보이지 않게 되고, 운영자가 대화 기록을 확인합니다.',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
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
              decoration: const InputDecoration(hintText: '덧붙일 말(선택)', border: OutlineInputBorder(), isDense: true),
            ),
            GradientButton(
              label: '신고하기',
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
    if (context.mounted) toast(context, '신고가 접수됐어요. 이 사람은 더 보이지 않습니다.');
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
      title: Text('${p.name}님을 차단할까요?', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      content: const Text('서로 보이지 않게 되고 대화방이 닫힙니다. 안전 센터에서 풀 수 있어요.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('차단', style: TextStyle(color: AppColors.danger))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await people.block(p.id);
    if (context.mounted) toast(context, '차단했어요');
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
            Flexible(
              child: Text(p.age == null ? p.name : '${p.name}, ${p.age}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
            ),
            if (p.verified) const Padding(padding: EdgeInsets.only(left: 6), child: VerifiedMark(size: 20)),
            const Spacer(),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded, color: AppColors.inkSoft),
              onSelected: (v) async {
                final done = v == 'report' ? await showReportSheet(ctx, p) : await confirmBlock(ctx, p);
                if (done && ctx.mounted) Navigator.pop(ctx, 'gone');
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'report', child: Text('신고')),
                PopupMenuItem(value: 'block', child: Text('차단')),
              ],
            ),
          ]),
          const SizedBox(height: 6),
          LangPair(person: p, size: 17),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            if (p.verified) const Tag(text: '사진인증', color: AppColors.teal),
            if (p.minor) const Tag(text: '청소년 구역', color: AppColors.indigo),
            if (p.place.isNotEmpty) Tag(text: p.place, color: AppColors.inkSoft),
            if (p.distance.isNotEmpty) Tag(text: p.distance, color: AppColors.inkSoft),
            if (activeLabel(p.active).isNotEmpty) Tag(text: activeLabel(p.active), color: AppColors.online),
            for (final f in p.fluent) Tag(text: '${Language.byCode(f).native} 유창', color: AppColors.inkSoft),
          ]),
          if (p.bio.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(p.bio, style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.ink)),
          ],
          if (p.interests.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final i in p.interests) Tag(text: i, color: AppColors.coral)]),
          ],
          const SizedBox(height: 20),
          if (canHello && !p.greeted)
            GradientButton(
              label: '인사하기',
              icon: Icons.waving_hand_rounded,
              onTap: () async {
                final ok = await sayHello(ctx, p);
                if (ok && ctx.mounted) Navigator.pop(ctx, 'hello');
              },
            )
          else if (p.greeted)
            const Center(child: Text('이미 인사했어요 — 상대의 인사를 기다리는 중', style: TextStyle(fontSize: 13, color: AppColors.inkFaint))),
        ],
      ),
    ),
  );
}
