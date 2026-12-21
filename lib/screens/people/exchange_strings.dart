import '../../l10n/tr.dart';

/// 언어 교환 화면 개편(2026-12-20, 빌드 80) 문구 — 5개 언어, 나머지는 영어.
class EX {
  static String get tabPartners => tr('친구', 'Partners', ja: '友達', zh: '语伴', tw: '語伴');
  static String get tabLearn => tr('AI 연습', 'AI practice', ja: 'AI練習', zh: 'AI 练习', tw: 'AI 練習');
  static String get tabChats => tr('채팅', 'Chats', ja: 'チャット', zh: '聊天', tw: '聊天');
  static String get tabMe => tr('나', 'Me', ja: 'マイ', zh: '我', tw: '我');

  static String get iSpeak => tr('내 언어', 'I speak', ja: '話せる言語', zh: '我会说', tw: '我會說');
  static String get iLearn => tr('배우는 언어', 'I learn', ja: '学ぶ言語', zh: '我在学', tw: '我在學');
  static String get hello => tr('인사하기', 'Say hello', ja: 'あいさつ', zh: '打招呼', tw: '打招呼');
  static String get helloSent => tr('인사 보냄', 'Hello sent', ja: '送信済み', zh: '已打招呼', tw: '已打招呼');
  static String get speaksMyTarget => tr('내가 배우는 언어를 쓰는 사람', 'Speaks the language you learn',
      ja: 'あなたが学ぶ言語を話す人', zh: '会说你在学的语言', tw: '會說你在學的語言');
  static String get learnsMyNative => tr('내 언어를 배우는 사람', 'Learns your language',
      ja: 'あなたの言語を学んでいる人', zh: '正在学你的语言', tw: '正在學你的語言');

  static String coldTitle(String a, String b) => tr('아직 $a ↔ $b 친구가 많지 않아요', 'Not many $a ↔ $b partners yet',
      ja: '$a ↔ $b の友達はまだ少ないです', zh: '$a ↔ $b 的语伴还不多', tw: '$a ↔ $b 的語伴還不多', /*L10N*/ x: {'ar': 'لا يوجد بعد كثير من شركاء $a ↔ $b', 'de': 'Noch wenige $a ↔ $b Partner', 'el': 'Ακόμα λίγοι φίλοι $a ↔ $b', 'es': 'Aún hay pocos compañeros $a ↔ $b', 'fa': 'هنوز هم‌صحبت $a ↔ $b زیادی نیست', 'fil': 'Kaunti pa ang $a ↔ $b partners', 'fr': 'Encore peu de partenaires $a ↔ $b', 'hi': 'अभी $a ↔ $b पार्टनर कम हैं', 'hu': 'Még kevés a $a ↔ $b partner', 'id': 'Belum banyak partner $a ↔ $b', 'it': 'Ancora pochi partner $a ↔ $b', 'kk': '$a ↔ $b серіктестері әзірге көп емес', 'km': 'ដៃគូ $a ↔ $b នៅមិនទាន់ច្រើនទេ', 'lo': 'ຄູ່ພາສາ $a ↔ $b ຍັງບໍ່ຫຼາຍເທື່ອ', 'mn': '$a ↔ $b түнш одоогоор цөөн байна', 'ms': 'Belum ramai rakan $a ↔ $b', 'my': '$a ↔ $b မိတ်ဖက် မများသေးပါ', 'nl': 'Nog weinig partners voor $a ↔ $b', 'pl': 'Na razie mało partnerów $a ↔ $b', 'pt': 'Ainda há poucos parceiros $a ↔ $b', 'ru': 'Пока мало партнёров $a ↔ $b', 'th': 'ยังมีคู่ภาษา $a ↔ $b ไม่มาก', 'tr': 'Henüz pek $a ↔ $b partneri yok', 'uz': 'Hozircha $a ↔ $b hamkorlari kam', 'vi': 'Chưa có nhiều bạn trao đổi $a ↔ $b'} /*END*/);
  static String get coldSub => tr('새 친구가 인사하면 알림으로 알려 드려요. 기다리는 동안 지도에서 다른 나라 사람을 찾거나 AI와 연습해 보세요.',
      "We'll notify you when someone says hello. Meanwhile, look for people on the map or practice with AI.",
      ja: '新しい友達があいさつしたら通知でお知らせします。待つ間は地図で他の国の人を探すか、AIと練習してみてください。',
      zh: '有人打招呼时会通知你。等待期间可以在地图上找其他国家的人，或和 AI 练习。',
      tw: '有人打招呼時會通知你。等待期間可以在地圖上找其他國家的人，或和 AI 練習。');
  static String get coldMap => tr('지도에서 찾기', 'Find on the map', ja: '地図で探す', zh: '在地图上找', tw: '在地圖上找');
  static String get coldAi => tr('AI와 연습하기', 'Practice with AI', ja: 'AIと練習', zh: '和 AI 练习', tw: '和 AI 練習');
  static String get coldInvite => tr('친구에게 앱 알리기', 'Tell a friend about the app', ja: '友達にアプリを教える', zh: '把应用告诉朋友', tw: '把應用告訴朋友');
  static String get inviteCopied => tr('앱 주소를 복사했어요. 친구에게 붙여 보내세요.', 'App link copied. Paste it to a friend.',
      ja: 'アプリのリンクをコピーしました。友達に送ってください。', zh: '已复制应用链接，发给朋友吧。', tw: '已複製應用連結，傳給朋友吧。');

  // 사람 방 도구 줄
  static String get toolTranslate => tr('번역', 'Translate', ja: '翻訳', zh: '翻译', tw: '翻譯');
  static String get toolFix => tr('교정', 'Correct', ja: '添削', zh: '纠正', tw: '糾正');
  static String get toolAi => tr('✦ AI 추천', '✦ AI help', ja: '✦ AIヒント', zh: '✦ AI 提示', tw: '✦ AI 提示');
  static String get hintTranslate => tr('말풍선을 누르면 번역돼요', 'Tap a bubble to translate it',
      ja: '吹き出しをタップすると翻訳されます', zh: '点击气泡即可翻译', tw: '點擊對話框即可翻譯');
  static String get hintFix => tr('고쳐 줄 상대의 말풍선을 길게 누르세요', "Long-press your partner's bubble to correct it",
      ja: '直したい相手の吹き出しを長押ししてください', zh: '长按对方的气泡来纠正', tw: '長按對方的對話框來糾正');
  static String get fixTitle => tr('문장 고쳐 주기', 'Correct this sentence', ja: '文を直してあげる', zh: '帮对方改句子', tw: '幫對方改句子');
  static String get fixSub => tr('더 자연스러운 문장으로 고쳐서 보내 주세요. 서로 고쳐 주는 것이 언어 교환이에요.',
      'Rewrite it more naturally and send it. Correcting each other is what language exchange is.',
      ja: 'より自然な文に直して送りましょう。お互いに直し合うのが言語交換です。',
      zh: '改成更自然的句子发给对方。互相纠正就是语言交换。', tw: '改成更自然的句子傳給對方。互相糾正就是語言交換。');
  static String get fixSend => tr('교정 보내기', 'Send correction', ja: '添削を送る', zh: '发送纠正', tw: '傳送糾正');
  static String get fixLabel => tr('교정', 'Correction', ja: '添削', zh: '纠正', tw: '糾正');
  static String get fixSame => tr('고친 곳이 없어요', 'Nothing was changed', ja: '変更がありません', zh: '没有改动', tw: '沒有改動');
  static String get menuFix => tr('이 문장 고쳐 주기', 'Correct this sentence', ja: 'この文を直す', zh: '纠正这句话', tw: '糾正這句話');
  static String get menuCopy => tr('복사', 'Copy', ja: 'コピー', zh: '复制', tw: '複製');
  static String get aiTitle => tr('AI 추천 문장', 'AI suggestions', ja: 'AIのおすすめ文', zh: 'AI 推荐句子', tw: 'AI 推薦句子');
  static String get aiSub => tr('문장을 누르면 입력칸에 들어가요. 고쳐서 보내세요.', 'Tap a sentence to put it in the box. Edit it before you send.',
      ja: '文をタップすると入力欄に入ります。直してから送りましょう。', zh: '点击句子放入输入框，修改后再发送。', tw: '點擊句子放入輸入框，修改後再傳送。');
  static String get aiFail => tr('추천을 만들지 못했어요', "Couldn't make suggestions", ja: 'おすすめを作れませんでした', zh: '无法生成推荐', tw: '無法產生推薦');
  static String get aiLocked => tr('chatlish+ 에서 열려요', 'Opens with chatlish+', ja: 'chatlish+ で開きます', zh: 'chatlish+ 可用', tw: 'chatlish+ 可用');
}
