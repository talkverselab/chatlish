import '../../l10n/tr.dart';

/// 포인트·다시 해 보기 화면 문구(5개 언어 — 나머지 화면 언어는 영어로 나온다).
class PT {
  static String points() => tr('포인트', 'Points', ja: 'ポイント', zh: '积分', tw: '點數');
  static String p(int n) => '${n}P';
  static String redo() => tr('다시 해 보기', 'Try again', ja: 'もう一度やってみる', zh: '再练一遍', tw: '再練一遍');
  static String redoSub(int n) => tr('고친 문장 $n개를 다시 말하거나 써 보세요', 'Say or write your $n corrected sentences again',
      ja: '直した文$n個をもう一度言うか書いてみましょう', zh: '把改过的 $n 句再说或写一遍', tw: '把改過的 $n 句再說或寫一遍');
  static String redoDone() => tr('다시 해 보기 완료', 'Practice done', ja: '練習完了', zh: '已练完', tw: '已練完');
  static String mine() => tr('내가 쓴 문장', 'What you wrote', ja: '自分が書いた文', zh: '你写的句子', tw: '你寫的句子');
  static String meant() => tr('하고 싶었던 말', 'What you wanted to say', ja: '言いたかったこと', zh: '你想说的话', tw: '你想說的話');
  static String better() => tr('이렇게 말해요', 'Say it like this', ja: 'こう言います', zh: '这样说', tw: '這樣說');
  static String hideAndTry() => tr('가리고 써 보기', 'Hide it and try', ja: '隠して書いてみる', zh: '遮住再试', tw: '遮住再試');
  static String hint() => tr('위 문장을 떠올려 쓰거나 말해 보세요', 'Write or say the sentence from memory', ja: '上の文を思い出して書くか話してみましょう', zh: '凭记忆写出或说出这句话', tw: '憑記憶寫出或說出這句話');
  static String check() => tr('확인', 'Check', ja: '確認', zh: '检查', tw: '檢查');
  static String peek() => tr('다시 보기', 'Show again', ja: 'もう一度見る', zh: '再看一眼', tw: '再看一眼');
  static String next() => tr('다음', 'Next', ja: '次へ', zh: '下一句', tw: '下一句');
  static String finish() => tr('끝내기', 'Finish', ja: '完了', zh: '完成', tw: '完成');
  static String right() => tr('맞았어요', 'That’s it', ja: '正解です', zh: '对了', tw: '對了');
  static String close() => tr('조금 달라요. 다시 보고 한 번 더 해 보세요.', 'Not quite. Look again and try once more.', ja: '少し違います。もう一度見てやってみましょう。', zh: '不太一样，再看一眼试一次。', tw: '不太一樣，再看一眼試一次。');
  static String micFail() => tr('잘 듣지 못했어요. 다시 말하거나 써 주세요.', 'Couldn’t hear that. Say it again or type it.', ja: 'うまく聞き取れませんでした。もう一度話すか入力してください。', zh: '没听清，请再说一遍或打字。', tw: '沒聽清楚，請再說一遍或打字。');
  static String micPerm() => tr('마이크 권한이 필요해요', 'Microphone access is needed', ja: 'マイクの許可が必要です', zh: '需要麦克风权限', tw: '需要麥克風權限');
  static String allDone() => tr('고친 문장을 모두 다시 했어요', 'You redid every corrected sentence', ja: '直した文をすべてやり直しました', zh: '改过的句子都练完了', tw: '改過的句子都練完了');
  static String earned(int n) => tr('+${n}P 받았어요', '+${n}P earned', ja: '+${n}P 獲得', zh: '获得 +${n}P', tw: '獲得 +${n}P');
  static String already() => tr('오늘 포인트는 이미 받았어요. 연습은 언제든 다시 할 수 있어요.', 'You already got today’s points. You can practice again anytime.', ja: '今日のポイントは受け取り済みです。練習はいつでもできます。', zh: '今天的积分已领取，随时可以再练。', tw: '今天的點數已領取，隨時可以再練。');
  static String improved() => tr('지난 약점을 고쳤어요', 'You fixed a past weak point', ja: '前回の弱点を克服しました', zh: '你改掉了上次的弱点', tw: '你改掉了上次的弱點');

  static String balance() => tr('내 포인트', 'My points', ja: 'マイポイント', zh: '我的积分', tw: '我的點數');
  static String today(int a, int b) => tr('오늘 $a / ${b}P', 'Today $a / ${b}P', ja: '今日 $a / ${b}P', zh: '今天 $a / ${b}P', tw: '今天 $a / ${b}P');
  static String streak(int n) => tr('$n일 연속', '$n-day streak', ja: '$n日連続', zh: '连续 $n 天', tw: '連續 $n 天');
  static String howTitle() => tr('오늘 받을 수 있는 포인트', 'Points you can earn today', ja: '今日もらえるポイント', zh: '今天可获得的积分', tw: '今天可獲得的點數');
  static String kind(String k) => switch (k) {
        'report' => tr('대화 리포트 받기', 'Get a conversation report', ja: '会話レポートを受け取る', zh: '获取对话报告', tw: '取得對話報告'),
        'redo' => tr('리포트의 고친 문장 다시 해 보기', 'Redo the corrected sentences in your report', ja: 'レポートの直した文をやり直す', zh: '把报告里改过的句子再练一遍', tw: '把報告裡改過的句子再練一遍'),
        'cards' => tr('오늘 복습 카드 끝내기', 'Finish today’s flashcards', ja: '今日の復習カードを終える', zh: '完成今天的复习卡片', tw: '完成今天的複習卡片'),
        'pron' => tr('발음 연습 3문장 엄지 위', 'Thumbs up on 3 pronunciation sentences', ja: '発音練習3文で高評価', zh: '发音练习 3 句获好评', tw: '發音練習 3 句獲好評'),
        'improved' => tr('다음 리포트에서 지난 약점 고치기', 'Fix a past weak point by your next report', ja: '次のレポートで前回の弱点を克服', zh: '在下一份报告中改掉上次的弱点', tw: '在下一份報告中改掉上次的弱點'),
        'streak' => tr('7일 연속으로 하기', 'Keep it up 7 days in a row', ja: '7日連続で続ける', zh: '连续坚持 7 天', tw: '連續堅持 7 天'),
        _ => k,
      };
  static String bonusTitle() => tr('보너스', 'Bonus', ja: 'ボーナス', zh: '奖励', tw: '獎勵');
  static String useTitle() => tr('포인트로 구독 할인', 'Subscription discount with points', ja: 'ポイントでサブスク割引', zh: '用积分抵扣订阅', tw: '用點數折抵訂閱');
  static String tier(int pts, int off) => tr('${pts}P → 다음 달 $off% 할인', '${pts}P → $off% off next month', ja: '${pts}P → 翌月$off%割引', zh: '${pts}P → 下个月减 $off%', tw: '${pts}P → 下個月折 $off%');
  static String useSoon() => tr('할인으로 바꾸기는 다음 업데이트에서 열려요. 포인트는 지금부터 쌓입니다.', 'Turning points into a discount opens in the next update. Your points count from today.',
      ja: '割引への交換は次のアップデートで始まります。ポイントは今から貯まります。', zh: '积分兑换折扣将在下次更新开放，积分从现在开始累计。', tw: '點數兌換折扣將在下次更新開放，點數從現在開始累計。');
  static String expire(int days) => tr('포인트는 받은 날부터 $days일 뒤 사라져요.', 'Points expire $days days after you earn them.', ja: 'ポイントは獲得日から$days日後に失効します。', zh: '积分在获得 $days 天后失效。', tw: '點數在獲得 $days 天後失效。');
  static String expiring(int n) => tr('곧 사라지는 포인트 ${n}P', '${n}P expiring soon', ja: 'まもなく失効 ${n}P', zh: '即将失效 ${n}P', tw: '即將失效 ${n}P');
  static String device() => tr('포인트는 이 폰의 계정에 쌓여요. 앱을 지우면 사라집니다.', 'Points belong to the account on this phone. They are lost if you delete the app.', ja: 'ポイントはこの端末のアカウントに貯まります。アプリを削除すると失われます。', zh: '积分记在这部手机的账号上，删除应用后会丢失。', tw: '點數記在這支手機的帳號上，刪除應用程式後會遺失。');
  static String profileSub(int bal, int today) => tr('${bal}P · 오늘 +${today}P', '${bal}P · +${today}P today', ja: '${bal}P · 今日 +${today}P', zh: '${bal}P · 今天 +${today}P', tw: '${bal}P · 今天 +${today}P');
  static String notiTitle() => tr('고친 문장, 다시 말해 볼까요?', 'Ready to redo your corrected sentences?', ja: '直した文、もう一度言ってみませんか?', zh: '把改过的句子再说一遍吧？', tw: '把改過的句子再說一遍吧？');
  static String notiBody(int n, int p) => tr('리포트에 다시 해 볼 문장이 $n개 있어요. +${p}P', '$n sentences from your report are waiting. +${p}P', ja: 'レポートにやり直す文が$n個あります。+${p}P', zh: '报告里有 $n 句等你再练。+${p}P', tw: '報告裡有 $n 句等你再練。+${p}P');
  static String notiSwitch() => tr('복습 알림', 'Review reminder', ja: '復習リマインダー', zh: '复习提醒', tw: '複習提醒');
  static String notiSwitchSub() => tr('리포트의 고친 문장을 다음 날 다시 해 보라고 알려요', 'Reminds you the next day to redo your corrected sentences', ja: 'レポートの直した文を翌日やり直すようお知らせします', zh: '第二天提醒你把报告里改过的句子再练一遍', tw: '隔天提醒你把報告裡改過的句子再練一遍');
}
