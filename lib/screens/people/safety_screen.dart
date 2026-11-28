import 'package:flutter/material.dart';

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
        title: const Text('언어 친구 프로필을 지울까요?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        content: const Text('프로필·사진·인사·대화방이 모두 지워집니다(신고가 걸린 대화는 처리 뒤 지워집니다). AI 친구와의 대화는 그대로 남아요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('지우기', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await people.deleteProfile();
      if (mounted) {
        toast(context, '프로필을 지웠어요');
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
        title: const Text('안전 센터', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          const Text('이용 규칙', style: h),
          const SizedBox(height: 6),
          const Text(
            '· 챗리쉬의 사람 만나기는 언어 교환을 위한 곳입니다.\n'
            '· 데이트·만남 요구, 성적인 내용, 돈·선물 요구, 광고, 괴롭힘은 금지입니다.\n'
            '· 청소년(만 14~17세)과 성인은 서로 보이지 않습니다.\n'
            '· 처음 3일은 전화번호·링크·메신저 아이디가 가려집니다.\n'
            '· 사람과의 대화는 신고 확인을 위해 마지막 메시지 후 90일 동안 서버에 보관됩니다.\n'
            '· 신고는 프로필·대화방의 메뉴에서 두 번 누르면 접수됩니다. 신고하면 서로 보이지 않게 됩니다.\n'
            '· 규칙을 어기면 경고 → 기간 정지 → 영구 정지됩니다.',
            style: body,
          ),
          const SizedBox(height: 22),
          const Text('차단한 사람', style: h),
          const SizedBox(height: 4),
          if (_blocks == null)
            const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
          else if (_blocks!.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('차단한 사람이 없어요', style: body))
          else
            for (final b in _blocks!)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AvatarBadge(index: (b['avatar'] as num?)?.toInt() ?? 0, size: 40),
                title: Text('${b['name']}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                subtitle: Text('${_day(b['at'])} 차단', style: const TextStyle(fontSize: 12)),
                trailing: TextButton(
                  onPressed: () async {
                    await people.unblock('${b['id']}');
                    _load();
                  },
                  child: const Text('풀기'),
                ),
              ),
          const SizedBox(height: 18),
          const Text('내 신고 내역', style: h),
          const SizedBox(height: 4),
          if (_reports != null && _reports!.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('신고한 내역이 없어요', style: body)),
          for (final r in _reports ?? const <Map<String, dynamic>>[])
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(reportReasons.firstWhere((x) => x.$1 == r['reason'], orElse: () => ('', '${r['reason']}')).$2,
                  style: const TextStyle(fontSize: 14)),
              subtitle: Text(_day(r['at']), style: const TextStyle(fontSize: 12)),
              trailing: Text(r['status'] == 'done' ? '처리됨' : '확인 중',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: r['status'] == 'done' ? AppColors.tealDeep : AppColors.warn)),
            ),
          if (people.hasProfile) ...[
            const SizedBox(height: 26),
            Center(
              child: TextButton(
                onPressed: _delete,
                child: const Text('언어 친구 프로필 지우기', style: TextStyle(color: AppColors.danger)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
