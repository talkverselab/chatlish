// 약점 처방 문제·대화 전 준비 카드·외국어 일기(2026-12-25 자산화 10일차) 문구 — 5개 화면 언어(ko·en·ja·zh·tw), 나머지는 영어로 나온다.
import 'tr.dart';

const _m = <String, List<String>>{
  // 열쇠: [ko, en, ja, zh, tw]
  'drill_title': ['약점 처방 문제', 'Practice for your weak points', '弱点の処方問題', '弱点练习题', '弱點練習題'],
  'drill_card': ['약점 처방 문제 풀기', 'Practise your weak points', '弱点を練習する', '练习你的弱点', '練習你的弱點'],
  'drill_card_sub': ['내 약점에 맞춘 문제 5개', '5 questions picked for your weak points', 'あなたの弱点に合わせた5問', '针对你的弱点挑选的 5 道题', '針對你的弱點挑選的 5 道題'],
  'your_answer': ['내 답 써 보기(선택)', 'Write your answer (optional)', '自分の答えを書く（任意）', '写下你的答案（可选）', '寫下你的答案（選填）'],
  'show_answer': ['정답 보기', 'Show answer', '答えを見る', '查看答案', '查看答案'],
  'answer': ['정답', 'Answer', '答え', '答案', '答案'],
  'got_it': ['알았어요', 'Got it', 'わかった', '明白了', '懂了'],
  'again': ['다시 볼래요', 'Review again', 'もう一度', '再看一遍', '再看一次'],
  'drill_done': ['다 풀었어요', 'All done', '全部終わりました', '全部做完了', '全部做完了'],
  'drill_empty': ['이 약점에 맞는 문제가 아직 없어요.', 'No questions for these weak points yet.', 'この弱点に合う問題はまだありません。', '还没有适合这些弱点的题目。', '還沒有適合這些弱點的題目。'],
  'load_fail': ['불러오지 못했어요. 다시 시도해 주세요.', "Couldn't load. Please try again.", '読み込めませんでした。もう一度お試しください。', '加载失败，请重试。', '載入失敗，請再試一次。'],
  'retry': ['다시 시도', 'Try again', '再試行', '重试', '重試'],
  'close': ['닫기', 'Close', '閉じる', '关闭', '關閉'],
  'more': ['다른 문제 더 풀기', 'More questions', '別の問題を解く', '再做几道题', '再做幾道題'],
  'prep_title': ['오늘 써 볼 표현', 'Try this today', '今日使ってみる表現', '今天试着用这个', '今天試著用這個'],
  'prep_try': ['대화에서 이렇게 말해 보세요', 'Try saying this in the chat', '会話でこう言ってみましょう', '聊天时试着这样说', '聊天時試著這樣說'],
  'diary_title': ['외국어 일기', 'Diary', '外国語日記', '外语日记', '外語日記'],
  'diary_sub': ['짧게 쓰고 바로 교정받기', 'Write a little, get it corrected', '短く書いて、すぐ添削', '写几句，马上批改', '寫幾句，馬上批改'],
  'diary_pick': ['오늘의 글감', "Today's prompts", '今日のお題', '今日题目', '今日題目'],
  'diary_other': ['다른 글감 보기', 'Show other prompts', '別のお題を見る', '换一批题目', '換一批題目'],
  'diary_free': ['자유롭게 쓰기', 'Write freely', '自由に書く', '自由写作', '自由寫作'],
  'diary_hint': ['배우는 언어로 써 보세요', "Write in the language you're learning", '学習中の言語で書いてみましょう', '用你正在学的语言写', '用你正在學的語言寫'],
  'diary_patterns': ['써 보면 좋은 표현', 'Useful patterns', '使ってみたい表現', '可以试用的句型', '可以試用的句型'],
  'diary_submit': ['교정받기', 'Get corrections', '添削してもらう', '获取批改', '取得批改'],
  'diary_checking': ['읽고 있어요…', 'Reading your entry…', '読んでいます…', '正在阅读…', '正在閱讀…'],
  'diary_fixed': ['고친 글', 'Corrected version', '添削後の文章', '批改后的文章', '批改後的文章'],
  'diary_edits': ['고친 곳', 'What changed', '直したところ', '修改之处', '修改之處'],
  'diary_good': ['잘 쓴 문장', 'Well written', 'よく書けた文', '写得好的句子', '寫得好的句子'],
  'diary_upgrade': ['한 단계 올린 문장', 'One step up', 'ワンランク上の文', '更进一步的说法', '更進一步的說法'],
  'diary_no_edits': ['고칠 곳이 없어요. 잘 썼어요!', 'Nothing to fix. Nicely written!', '直すところはありません。よく書けています！', '没有需要修改的地方，写得很好！', '沒有需要修改的地方，寫得很好！'],
  'diary_limit_free': ['오늘의 무료 교정을 다 썼어요. chatlish+에서는 하루 10편까지 교정받을 수 있어요.', "You've used today's free correction. With chatlish+ you get up to 10 a day.", '今日の無料添削は使い切りました。chatlish+ なら1日10件まで添削できます。', '今天的免费批改已用完。chatlish+ 每天可批改 10 篇。', '今天的免費批改已用完。chatlish+ 每天可批改 10 篇。'],
  'diary_limit_pro': ['오늘은 교정을 다 받았어요. 내일 다시 써 보세요.', "That's all the corrections for today. Come back tomorrow.", '今日の添削はここまでです。また明日どうぞ。', '今天的批改次数已用完，明天再来吧。', '今天的批改次數已用完，明天再來吧。'],
  'diary_wrong_lang': ['배우는 언어로 써 주세요.', "Please write in the language you're learning.", '学習中の言語で書いてください。', '请用你正在学的语言写。', '請用你正在學的語言寫。'],
  'diary_short': ['조금 더 길게 써 주세요.', 'Please write a little more.', 'もう少し長く書いてください。', '请再多写一点。', '請再多寫一點。'],
  'diary_long': ['글이 너무 길어요. 2,000자 안으로 줄여 주세요.', 'That is too long. Please keep it under 2,000 characters.', '長すぎます。2,000字以内にしてください。', '太长了，请控制在 2,000 字以内。', '太長了，請控制在 2,000 字以內。'],
  'diary_again': ['새 일기 쓰기', 'Write another', 'もう一つ書く', '再写一篇', '再寫一篇'],
  'diary_local': ['일기는 서버에 저장하지 않고 이 폰에만 남아요.', "Your entries stay on this phone; we don't keep them on our server.", '日記はサーバーに保存せず、この端末にだけ残ります。', '日记不会保存在服务器上，只留在这部手机里。', '日記不會儲存在伺服器上，只留在這支手機裡。'],
  'diary_past': ['지난 일기', 'Past entries', '過去の日記', '以前的日记', '以前的日記'],
};

const _order = ['ko', 'en', 'ja', 'zh', 'tw'];

String sl(String key) {
  final i = _order.indexOf(uiLang);
  return _m[key]![i < 0 ? 1 : i];
}

String slScore(int n, int ok) => tr('$n문제 중 $ok문제를 알았어요', 'You knew $ok of $n', ja: '$n問中 $ok問わかりました', zh: '$n 题中答对 $ok 题', tw: '$n 題中答對 $ok 題');
String slQuota(int n) => tr('오늘 남은 교정 $n편', '$n correction${n == 1 ? '' : 's'} left today', ja: '今日の残り添削 $n件', zh: '今天还可批改 $n 篇', tw: '今天還可批改 $n 篇');
String slEdits(int n) => tr('고친 곳 $n곳', '$n fix${n == 1 ? '' : 'es'}', ja: '$nか所を修正', zh: '修改 $n 处', tw: '修改 $n 處');
