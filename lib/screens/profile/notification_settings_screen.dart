import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../services/account_service.dart';
import '../../services/push_service.dart';
import '../../services/reminder_service.dart';
import '../../theme/app_colors.dart';
import '../points/points_strings.dart';

/// 알림 설정(2026-12-19 사용자 "알림들을 넣어야지 설정도"): 종류별로 켜고 끈다.
/// 새 메시지·인사·리포트 도착은 서버가 보내는 푸시, 매일 대화 알림은 폰 안에서 예약하는 알림이다.
class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  static String title() => tr('알림', 'Notifications', ja: '通知', zh: '通知', tw: '通知');

  /// 프로필 줄에 보이는 요약.
  static String summary() {
    final n = [
      if (account.peopleEnabled && push.prefs['msg']!) 1,
      if (account.peopleEnabled && push.prefs['hello']!) 1,
      if (push.prefs['report']!) 1,
    ].length;
    final pushOn = push.allowed && n > 0;
    if (!pushOn && !reminder.on) return tr('꺼짐', 'Off', ja: 'オフ', zh: '关闭', tw: '關閉');
    return [if (pushOn) tr('켜짐', 'On', ja: 'オン', zh: '开启', tw: '開啟'), if (reminder.on) reminder.label].join(' · ');
  }

  static String reminderBody() => tr('오늘도 한마디 나눠 볼까요?', 'Time for today’s chat — say a few lines!', ja: '今日もひとこと話してみませんか?', zh: '今天也来聊几句吧!', tw: '今天也來聊幾句吧!');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(title(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([push, reminder, account]),
        builder: (context, _) {
          final blocked = push.asked && !push.allowed;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (blocked)
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.coralSoft, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.notifications_off_outlined, color: AppColors.coralDeep, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('폰 설정에서 Chatlish 알림이 꺼져 있어요. 폰 설정 > 알림에서 허용해 주세요.', 'Notifications for Chatlish are turned off on this phone. Allow them in Settings > Notifications.',
                            ja: 'この端末でChatlishの通知がオフになっています。設定 > 通知で許可してください。', zh: '此手机已关闭 Chatlish 的通知。请在设置 > 通知中允许。', tw: '這支手機已關閉 Chatlish 的通知。請在設定 > 通知中允許。'),
                        style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.ink),
                      ),
                    ),
                  ]),
                ),
              if (account.peopleEnabled) ...[
                _head(tr('언어 친구', 'Language partners', ja: '言語パートナー', zh: '语伴', tw: '語伴')),
                _card([
                  _switch(
                    tr('새 메시지', 'New messages', ja: '新しいメッセージ', zh: '新消息', tw: '新訊息'),
                    tr('언어 친구가 메시지를 보내면 알려 드려요', 'When a language partner sends you a message', ja: '言語パートナーからメッセージが届いたとき', zh: '语伴给你发消息时', tw: '語伴傳訊息給你時'),
                    'msg',
                  ),
                  _line(),
                  _switch(
                    tr('받은 인사·매칭', 'Hellos and matches', ja: 'あいさつ・マッチ', zh: '招呼与配对', tw: '招呼與配對'),
                    tr('누군가 인사를 보내거나 서로 인사해 대화방이 열리면', 'When someone says hi or a chat opens', ja: 'あいさつが届いたとき、チャットが開いたとき', zh: '有人打招呼或聊天开启时', tw: '有人打招呼或聊天開啟時'),
                    'hello',
                  ),
                ]),
                const SizedBox(height: 22),
              ],
              _head(tr('학습', 'Learning', ja: '学習', zh: '学习', tw: '學習')),
              _card([
                _switch(
                  tr('리포트 도착', 'Report ready', ja: 'レポート到着', zh: '报告已生成', tw: '報告已完成'),
                  tr('대화 리포트가 만들어지면 알려 드려요', 'When your conversation report is ready', ja: '会話レポートができあがったとき', zh: '对话报告生成后', tw: '對話報告完成後'),
                  'report',
                ),
                _line(),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.teal,
                  title: Text(PT.notiSwitch(), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  subtitle: Text(PT.notiSwitchSub(), style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                  value: reminder.redoOn,
                  onChanged: reminder.setRedoOn,
                ),
                _line(),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.teal,
                  title: Text(tr('매일 대화 알림', 'Daily chat reminder', ja: '毎日の会話リマインダー', zh: '每日聊天提醒', tw: '每日聊天提醒'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  subtitle: Text(
                    reminder.on ? tr('매일 ${reminder.label}', 'Every day at ${reminder.label}', ja: '毎日 ${reminder.label}', zh: '每天 ${reminder.label}', tw: '每天 ${reminder.label}', /*L10N*/ x: {'ar': 'يوميًا في ${reminder.label}', 'de': 'Täglich um ${reminder.label}', 'el': 'Κάθε μέρα στις ${reminder.label}', 'es': 'Todos los días a las ${reminder.label}', 'fa': 'هر روز ساعت ${reminder.label}', 'fil': 'Araw-araw sa ${reminder.label}', 'fr': 'Tous les jours à ${reminder.label}', 'hi': 'हर दिन ${reminder.label} बजे', 'hu': 'Minden nap ${reminder.label}-kor', 'id': 'Setiap hari pukul ${reminder.label}', 'it': 'Ogni giorno alle ${reminder.label}', 'kk': 'Күн сайын ${reminder.label}', 'km': 'រៀងរាល់ថ្ងៃ ម៉ោង ${reminder.label}', 'lo': 'ທຸກມື້ ເວລາ ${reminder.label}', 'mn': 'Өдөр бүр ${reminder.label}', 'ms': 'Setiap hari pada ${reminder.label}', 'my': 'နေ့တိုင်း ${reminder.label} မှာ', 'nl': 'Elke dag om ${reminder.label}', 'pl': 'Codziennie o ${reminder.label}', 'pt': 'Todo dia às ${reminder.label}', 'ru': 'Каждый день в ${reminder.label}', 'th': 'ทุกวันเวลา ${reminder.label}', 'tr': 'Her gün saat ${reminder.label}', 'uz': 'Har kuni soat ${reminder.label} da', 'vi': 'Mỗi ngày lúc ${reminder.label}'} /*END*/) : tr('정한 시각에 하루 한 번', 'Once a day at the time you choose', ja: '決めた時刻に1日1回', zh: '每天在你设定的时间提醒一次', tw: '每天在你設定的時間提醒一次'),
                    style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
                  ),
                  value: reminder.on,
                  onChanged: (v) => v ? _pickTime(context) : reminder.disable(),
                ),
                if (reminder.on) ...[
                  _line(),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(tr('시각', 'Time', ja: '時刻', zh: '时间', tw: '時間'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    trailing: Text(reminder.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
                    onTap: () => _pickTime(context),
                  ),
                ],
              ]),
              const SizedBox(height: 16),
              Text(
                tr('앱을 보고 있는 동안에는 알림을 띄우지 않아요.', "Notifications aren't shown while you're using the app.", ja: 'アプリを開いている間は通知を表示しません。', zh: '使用应用时不会弹出通知。', tw: '使用 App 時不會跳出通知。'),
                style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute));
    if (t == null) return;
    final ok = await reminder.enable(t.hour * 60 + t.minute, title: 'Chatlish', body: reminderBody());
    if (!ok) {
      messenger.showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(tr('폰 설정에서 알림을 허용해 주세요', 'Allow notifications in Settings', ja: '設定で通知を許可してください', zh: '请在设置中允许通知', tw: '請在設定中允許通知'))));
    }
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Text(t, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.inkSoft, letterSpacing: 0.2)),
      );

  Widget _card(List<Widget> children) => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.line)),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );

  Widget _line() => const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: AppColors.line);

  Widget _switch(String title, String sub, String kind) => SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        activeThumbColor: Colors.white,
        activeTrackColor: AppColors.teal,
        title: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
        subtitle: Text(sub, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        value: push.prefs[kind]! && push.allowed,
        onChanged: (v) => push.setPref(kind, v),
      );
}
