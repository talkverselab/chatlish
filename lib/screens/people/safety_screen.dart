import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../services/people_service.dart';
import '../../theme/app_colors.dart';
import 'person_widgets.dart';

/// 안전 센터 — 이용 규칙, 차단 목록, 내 신고 내역, 프로필 지우기.
class SafetyScreen extends StatefulWidget {
  const SafetyScreen({super.key});

  @override
  State<SafetyScreen> createState() => _SafetyScreenState();
}

class _SafetyScreenState extends State<SafetyScreen> {
  List<Map<String, dynamic>>? _blocks, _reports;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!people.hasProfile) return setState(() => _blocks = _reports = const []);
    try {
      final b = await people.blocks(), r = await people.myReports();
      if (mounted) {
        setState(() {
          _blocks = b;
          _reports = r;
        });
      }
    } on PeopleError {
      if (mounted) setState(() => _blocks = _reports = const []);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
            tr('언어 친구 프로필을 지울까요?', 'Delete your language partner profile?',
                ja: '言語パートナーのプロフィールを削除しますか？', zh: '要删除语伴个人资料吗？', tw: '要刪除語伴個人檔案嗎？'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: Text(tr('프로필·사진·인사·대화방이 모두 지워집니다(신고가 걸린 대화는 처리 뒤 지워집니다). AI 친구와의 대화는 그대로 남아요.',
            'Your profile, photos, hellos and chats will all be deleted (chats under a report are deleted after the report is handled). Your chats with AI friends stay.',
            ja: 'プロフィール・写真・あいさつ・チャットがすべて削除されます（通報中の会話は対応後に削除されます）。AIフレンドとの会話はそのまま残ります。',
            zh: '个人资料、照片、招呼和聊天将全部删除（被举报的聊天会在处理后删除）。与 AI 朋友的聊天会保留。',
            tw: '個人檔案、照片、招呼和聊天將全部刪除（被檢舉的聊天會在處理後刪除）。與 AI 朋友的聊天會保留。')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('지우기', 'Delete', ja: '削除', zh: '删除', tw: '刪除'), style: const TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await people.deleteProfile();
      if (mounted) {
        toast(context, tr('프로필을 지웠어요', 'Profile deleted', ja: 'プロフィールを削除しました', zh: '已删除个人资料', tw: '已刪除個人檔案'));
        Navigator.pop(context);
      }
    } on PeopleError catch (e) {
      if (mounted) toast(context, e.message);
    }
  }

  String _day(dynamic at) {
    final d = DateTime.fromMillisecondsSinceEpoch((at as num).toInt());
    return '${d.year}.${d.month}.${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    const h = TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink);
    const body = TextStyle(fontSize: 13, height: 1.6, color: AppColors.inkSoft);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(tr('안전 센터', 'Safety Center', ja: 'セーフティセンター', zh: '安全中心', tw: '安全中心'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          Text(tr('이용 규칙', 'Rules', ja: '利用ルール', zh: '使用规则', tw: '使用規則'), style: h),
          const SizedBox(height: 6),
          Text(
            tr(
              '· 챗리쉬의 사람 만나기는 언어 교환을 위한 곳입니다.\n'
                  '· 데이트·만남 요구, 성적인 내용, 돈·선물 요구, 광고, 괴롭힘은 금지입니다.\n'
                  '· 언어 교환은 만 18세 이상만 쓸 수 있습니다.\n'
                  '· 처음 3일은 전화번호·링크·메신저 아이디가 가려집니다.\n'
                  '· 사람과의 대화는 신고 확인을 위해 마지막 메시지 후 90일 동안 서버에 보관됩니다.\n'
                  '· 신고는 프로필·대화방의 메뉴에서 두 번 누르면 접수됩니다. 신고하면 서로 보이지 않게 됩니다.\n'
                  '· 규칙을 어기면 경고 → 기간 정지 → 영구 정지됩니다.',
              '· Meeting people on Chatlish is for language exchange.\n'
                  '· Asking for dates or meetups, sexual content, asking for money or gifts, advertising and harassment are not allowed.\n'
                  '· Language exchange is for ages 18 and over only.\n'
                  '· For the first 3 days, phone numbers, links and messenger IDs are hidden.\n'
                  '· Chats with people are kept on our servers for 90 days after the last message so reports can be checked.\n'
                  '· To report, tap twice from the menu on a profile or in a chat. Once you report someone, you no longer see each other.\n'
                  '· Breaking the rules leads to a warning → temporary suspension → permanent ban.',
              ja: '· Chatlishで人と出会う機能は、言語交換のための場所です。\n'
                  '· デートや会うことの要求、性的な内容、金銭・贈り物の要求、広告、嫌がらせは禁止です。\n'
                  '· 言語交換は18歳以上の方のみ利用できます。\n'
                  '· 最初の3日間は、電話番号・リンク・メッセンジャーIDが非表示になります。\n'
                  '· 人との会話は、通報の確認のため最後のメッセージから90日間サーバーに保管されます。\n'
                  '· 通報はプロフィール・チャットのメニューから2タップで受け付けます。通報するとお互いに表示されなくなります。\n'
                  '· ルールに違反すると、警告 → 一時停止 → 永久停止となります。',
              zh: '· Chatlish 的真人语伴功能仅用于语言交换。\n'
                  '· 禁止要求约会或见面、色情内容、索要钱财或礼物、广告以及骚扰。\n'
                  '· 语言交换仅限年满18周岁的用户使用。\n'
                  '· 前3天内，电话号码、链接和聊天软件账号会被隐藏。\n'
                  '· 为核实举报，与真人的聊天记录会在最后一条消息后在服务器上保存90天。\n'
                  '· 在个人资料或聊天的菜单中点两下即可举报。举报后双方将互相不可见。\n'
                  '· 违反规则将依次受到警告 → 限期停用 → 永久封禁。',
              tw: '· Chatlish 的真人語伴功能僅用於語言交換。\n'
                  '· 禁止要求約會或見面、色情內容、索要錢財或禮物、廣告以及騷擾。\n'
                  '· 語言交換僅限年滿18歲的使用者使用。\n'
                  '· 前3天內，電話號碼、連結和通訊軟體帳號會被隱藏。\n'
                  '· 為查證檢舉，與真人的聊天記錄會在最後一則訊息後在伺服器上保存90天。\n'
                  '· 在個人檔案或聊天的選單中點兩下即可檢舉。檢舉後雙方將互相看不到對方。\n'
                  '· 違反規則將依序受到警告 → 限期停權 → 永久停權。',
            ),
            style: body,
          ),
          const SizedBox(height: 22),
          Text(tr('차단한 사람', 'Blocked people', ja: 'ブロックした人', zh: '已拉黑的人', tw: '已封鎖的人'), style: h),
          const SizedBox(height: 4),
          if (_blocks == null)
            const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (_blocks!.isEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(tr('차단한 사람이 없어요', "You haven't blocked anyone", ja: 'ブロックした人はいません', zh: '没有拉黑任何人', tw: '沒有封鎖任何人'),
                    style: body))
          else
            for (final b in _blocks!)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AvatarBadge(index: (b['avatar'] as num?)?.toInt() ?? 0, size: 40),
                title: Text('${b['name']}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    tr('${_day(b['at'])} 차단', 'Blocked ${_day(b['at'])}',
                        ja: '${_day(b['at'])} にブロック', zh: '${_day(b['at'])} 拉黑', tw: '${_day(b['at'])} 封鎖'),
                    style: const TextStyle(fontSize: 12)),
                trailing: TextButton(
                  onPressed: () async {
                    await people.unblock('${b['id']}');
                    _load();
                  },
                  child: Text(tr('풀기', 'Unblock', ja: '解除', zh: '解除', tw: '解除')),
                ),
              ),
          const SizedBox(height: 18),
          Text(tr('내 신고 내역', 'My reports', ja: '通報履歴', zh: '我的举报记录', tw: '我的檢舉記錄'), style: h),
          const SizedBox(height: 4),
          if (_reports != null && _reports!.isEmpty)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(tr('신고한 내역이 없어요', "You haven't reported anyone", ja: '通報した履歴はありません', zh: '没有举报记录', tw: '沒有檢舉記錄'),
                    style: body)),
          for (final r in _reports ?? const <Map<String, dynamic>>[])
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(reportReasons.firstWhere((x) => x.$1 == r['reason'], orElse: () => ('', '${r['reason']}')).$2,
                  style: const TextStyle(fontSize: 14)),
              subtitle: Text(_day(r['at']), style: const TextStyle(fontSize: 12)),
              trailing: Text(
                  r['status'] == 'done'
                      ? tr('처리됨', 'Resolved', ja: '対応済み', zh: '已处理', tw: '已處理')
                      : tr('확인 중', 'In review', ja: '確認中', zh: '核实中', tw: '查證中'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: r['status'] == 'done' ? AppColors.tealDeep : AppColors.warn)),
            ),
          if (people.hasProfile) ...[
            const SizedBox(height: 26),
            Center(
              child: TextButton(
                onPressed: _delete,
                child: Text(tr('언어 친구 프로필 지우기', 'Delete language partner profile', ja: '言語パートナーのプロフィールを削除', zh: '删除语伴个人资料', tw: '刪除語伴個人檔案'),
                    style: const TextStyle(color: AppColors.danger)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
