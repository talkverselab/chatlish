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

  // 인사(첫 문장) — 2026-12-27: 인사에 한 줄을 붙여 보내고, 상대가 답하면 방이 열린다.
  static String helloTo(String n) => tr('$n님에게 인사하기', 'Say hello to $n', ja: '$nさんにあいさつ', zh: '向 $n 打招呼', tw: '向 $n 打招呼');
  static String replyTo(String n) => tr('$n님에게 답하기', 'Reply to $n', ja: '$nさんに返事', zh: '回复 $n', tw: '回覆 $n');
  static String get helloSub => tr('첫 문장 한 줄을 붙여 보내요. 상대가 답하면 대화방이 열립니다.', 'Send one opening line. A chat opens when they reply.',
      ja: '最初のひとことを添えて送ります。相手が返事をするとチャットが開きます。', zh: '附上一句开场白。对方回复后就会开启聊天。', tw: '附上一句開場白。對方回覆後就會開啟聊天。');
  static String get replySub => tr('답하면 바로 대화방이 열려요.', 'Reply and your chat opens right away.',
      ja: '返事をするとすぐにチャットが開きます。', zh: '回复后立即开启聊天。', tw: '回覆後立即開啟聊天。');
  static String get helloHint => tr('예: 안녕하세요! 같이 연습해요', "e.g. Hi! Let's practice together", ja: '例：こんにちは！一緒に練習しましょう', zh: '例如：你好！一起练习吧', tw: '例如：你好！一起練習吧');
  static String get helloSend => tr('인사 보내기', 'Send hello', ja: 'あいさつを送る', zh: '发送招呼', tw: '傳送招呼');
  static String get replySend => tr('답하고 대화 시작', 'Reply and start chatting', ja: '返事してチャット開始', zh: '回复并开始聊天', tw: '回覆並開始聊天');
  static String helloWaiting(String n) => tr('$n님에게 인사를 보냈어요 — 답이 오면 대화방이 열려요', 'Hello sent to $n — a chat opens when they reply',
      ja: '$nさんにあいさつを送りました — 返事が来るとチャットが開きます', zh: '已向 $n 打招呼 — 对方回复后开启聊天', tw: '已向 $n 打招呼 — 對方回覆後開啟聊天');
  static String starterLearn(String lang) => tr('안녕하세요! $lang 배우고 있어요. 같이 연습할래요?', "Hi! I'm learning $lang. Want to practice together?",
      ja: 'こんにちは！$langを勉強しています。一緒に練習しませんか？', zh: '你好！我在学$lang，要不要一起练习？', tw: '你好！我在學$lang，要不要一起練習？');
  static String starterTeach(String lang) => tr('안녕하세요! $lang 연습 도와줄 수 있어요 🙂', 'Hi! I can help you practice $lang 🙂',
      ja: 'こんにちは！$langの練習、手伝えます 🙂', zh: '你好！我可以帮你练习$lang 🙂', tw: '你好！我可以幫你練習$lang 🙂');
  static String hellosLeft(int n) => tr('오늘 인사 $n번 남음', '$n hellos left today', ja: '今日のあいさつ 残り$n回', zh: '今日还可打招呼 $n 次', tw: '今日還可打招呼 $n 次');
  static String get verifyFirstTitle => tr('첫 인사 전에 사진인증이 필요해요', 'Verify your photo before your first hello',
      ja: '最初のあいさつの前に写真認証が必要です', zh: '第一次打招呼前需要照片认证', tw: '第一次打招呼前需要照片認證');
  static String get verifyFirstSub => tr('서로 안심하고 만나도록, 사진인증을 마친 사람만 다른 사람에게 보여요. 프로필 사진을 올리고 셀카로 본인임을 확인해 주세요.',
      'To keep everyone safe, only photo-verified people are shown to others. Add a profile photo and confirm it is you with a selfie.',
      ja: '安心して出会えるよう、写真認証を終えた人だけが他の人に表示されます。プロフィール写真を載せて、セルフィーで本人確認をしてください。',
      zh: '为了让大家安心交流，只有完成照片认证的人才会显示给他人。请上传头像并用自拍确认是本人。',
      tw: '為了讓大家安心交流，只有完成照片認證的人才會顯示給他人。請上傳大頭照並用自拍確認是本人。');
  static String get verifyFirstGo => tr('사진 올리고 인증하기', 'Add photo and verify', ja: '写真を載せて認証する', zh: '上传照片并认证', tw: '上傳照片並認證');

  // 받은 인사(채팅 탭 맨 위)
  static String requests(int n) => tr('받은 인사 $n', 'Hellos $n', ja: 'もらったあいさつ $n', zh: '收到的招呼 $n', tw: '收到的招呼 $n');
  static String get requestsSub => tr('답하면 바로 대화방이 열려요', 'Reply to open a chat', ja: '返事をするとチャットが開きます', zh: '回复即可开启聊天', tw: '回覆即可開啟聊天');
  static String get reply => tr('답하기', 'Reply', ja: '返事', zh: '回复', tw: '回覆');
  static String get noLine => tr('인사를 보냈어요 👋', 'Said hello 👋', ja: 'あいさつしました 👋', zh: '向你打了招呼 👋', tw: '向你打了招呼 👋');
  static String get sentTitle => tr('답을 기다리는 인사', 'Waiting for a reply', ja: '返事待ちのあいさつ', zh: '等待回复的招呼', tw: '等待回覆的招呼');

  // 탭(2026-12-27 구조 개편: 찾기 · 채팅 · 연습 · 나)
  static String get tabFind => tr('찾기', 'Find', ja: '探す', zh: '查找', tw: '尋找');
  static String get tabPractice => tr('연습', 'Practice', ja: '練習', zh: '练习', tw: '練習');

  // 찾기 화면의 AI 구획 — AI 는 어디서나 AI 로 읽히게
  static String get aiSection => tr('AI 연습 상대', 'AI practice partners', ja: 'AI練習相手', zh: 'AI 练习对象', tw: 'AI 練習對象');
  static String get aiSectionSub => tr('실제 사람이 아니에요. 답을 기다리는 동안 연습해 보세요.', 'Not real people. Practice while you wait for a reply.',
      ja: '実在の人ではありません。返事を待つ間に練習しましょう。', zh: '不是真人。等待回复时先练习吧。', tw: '不是真人。等待回覆時先練習吧。');
  static String get aiChatNow => tr('바로 대화', 'Chat now', ja: 'すぐ話す', zh: '马上聊', tw: '馬上聊');
  static String aiSetIn(String city) => city.isEmpty ? 'AI' : tr('AI · $city 설정', 'AI · set in $city', ja: 'AI · $city設定', zh: 'AI · 设定在$city', tw: 'AI · 設定在$city');
  static String get peopleSection => tr('언어 친구', 'Language partners', ja: '言語パートナー', zh: '语伴', tw: '語伴');
  static String get waitPractice => tr('답을 기다리는 동안 AI와 연습하기', 'Practice with AI while you wait', ja: '返事を待つ間にAIと練習', zh: '等待回复时和 AI 练习', tw: '等待回覆時和 AI 練習');

  // ---- 2026-12-27 상품 구성(사용자 결정): 무료 인사 하루 10명·chatlish+ 30명, 안전 설정은 누구에게나 무료, 창립 멤버 혜택 ----
  static String helloLimitFree(int n) => tr('오늘은 새 인사 $n번을 다 썼어요. 받은 인사에는 계속 답할 수 있어요 — chatlish+ 는 하루 30명이에요',
      "You've used today's $n new hellos. You can still reply to hellos you received — chatlish+ gives you 30 a day",
      ja: '今日の新しいあいさつ$n回を使い切りました。届いたあいさつにはいつでも返事できます — chatlish+ なら1日30人です',
      zh: '今天的 $n 次新招呼已用完。收到的招呼仍可随时回复 — chatlish+ 每天 30 人',
      tw: '今天的 $n 次新招呼已用完。收到的招呼仍可隨時回覆 — chatlish+ 每天 30 人');
  static String helloLimitPro(int n) => tr('오늘은 새 인사 $n번을 다 썼어요. 내일 다시 할 수 있어요', "You've used today's $n new hellos. Try again tomorrow",
      ja: '今日の新しいあいさつ$n回を使い切りました。また明日どうぞ', zh: '今天的 $n 次新招呼已用完，明天再来吧', tw: '今天的 $n 次新招呼已用完，明天再來吧');
  static String inboxFull(String n) => tr('$n님은 오늘 인사를 많이 받았어요. 내일 다시 해 보세요', '$n has received a lot of hellos today. Try again tomorrow',
      ja: '$nさんは今日たくさんのあいさつを受け取りました。また明日どうぞ', zh: '$n 今天收到的招呼已经很多了，明天再试试吧', tw: '$n 今天收到的招呼已經很多了，明天再試試吧');
  static String get recvVerified => tr('사진인증한 사람만 나에게 인사', 'Only photo-verified people can say hello to me',
      ja: '写真認証済みの人だけが自分にあいさつできる', zh: '只有通过照片认证的人可以向我打招呼', tw: '只有通過照片認證的人可以向我打招呼');
  static String get recvVerifiedSub => tr('누구에게나 무료인 안전 설정이에요.', 'A safety setting that is free for everyone.',
      ja: '誰でも無料で使える安全設定です。', zh: '人人免费的安全设置。', tw: '人人免費的安全設定。');
  static String get activeNow => tr('지금 활동 중인 사람만', 'Active now only', ja: '今アクティブな人のみ', zh: '仅限当前在线的人', tw: '僅限目前上線的人');
  static String get founderTitle => tr('창립 멤버 혜택', 'Founding member benefit', ja: '創設メンバー特典', zh: '创始成员礼遇', tw: '創始成員禮遇');
  static String founderUntil(String d) => tr('사진인증을 마친 초기 멤버라서 chatlish+ 가 $d까지 열려 있어요. 결제는 없고, 끝나면 무료로 돌아가요.',
      "You verified your photo as an early member, so chatlish+ is on until $d. There's no charge, and it returns to free afterwards.",
      ja: '写真認証を済ませた初期メンバーのため、chatlish+ が$dまで使えます。請求はなく、終了後は無料に戻ります。',
      zh: '你是完成照片认证的早期成员，chatlish+ 已开放至 $d。不会扣费，到期后恢复免费。',
      tw: '你是完成照片認證的早期成員，chatlish+ 已開放至 $d。不會扣款，到期後恢復免費。');
  static String get exchangeFree => tr('언어 교환은 계속 무료예요 — 인사 하루 10명, 받은 인사, 전 세계 지도, 번역, 서로 고쳐 주기',
      'Language exchange stays free — 10 hellos a day, hellos you receive, the world map, translation, correcting each other',
      ja: '言語交換はずっと無料 — あいさつ1日10人、届いたあいさつ、世界地図、翻訳、添削し合い',
      zh: '语言交换始终免费 — 每天 10 次招呼、收到的招呼、世界地图、翻译、互相纠正',
      tw: '語言交換始終免費 — 每天 10 次招呼、收到的招呼、世界地圖、翻譯、互相糾正');

  // ---- 2026-12-27 듀엣 리뷰 뒤: 첫 질문 카드·대화 방식·초대·교정 복습 카드 ----
  static String get askTitle => tr('이런 걸 물어보세요', 'Try asking', ja: 'こんなことを聞いてみましょう', zh: '可以这样问', tw: '可以這樣問');
  static String get askSub => tr('누르면 상대의 언어로 바꿔 입력칸에 넣어요', 'Tap to put it in the box in their language',
      ja: 'タップすると相手の言語に直して入力欄に入れます', zh: '点一下会翻成对方的语言并放进输入框', tw: '點一下會翻成對方的語言並放進輸入框');
  static String askShared(String tag) => tr('저도 $tag 좋아해요! 어떻게 시작하게 됐어요?', 'I like $tag too! How did you get into it?',
      ja: '私も$tagが好きです！始めたきっかけは何ですか？', zh: '我也喜欢$tag！你是怎么开始的？', tw: '我也喜歡$tag！你是怎麼開始的？');
  static String askTheir(String tag) => tr('$tag 좋아하신다고요? 요즘은 어떤 걸 즐기세요?', 'You’re into $tag? What have you been enjoying lately?',
      ja: '$tagがお好きなんですね。最近は何を楽しんでいますか？', zh: '你喜欢$tag？最近在享受什么？', tw: '你喜歡$tag？最近在享受什麼？');
  static String askWhy(String lang) => tr('$lang는 왜 배우게 됐어요?', 'What made you start learning $lang?',
      ja: 'どうして$langを学び始めたんですか？', zh: '你为什么开始学$lang？', tw: '你為什麼開始學$lang？');
  static String get askDay => tr('오늘 하루는 어땠어요?', 'How was your day today?', ja: '今日はどんな一日でしたか？', zh: '你今天过得怎么样？', tw: '你今天過得怎麼樣？');
  static String askCity(String city) => tr('$city는 어떤 곳이에요? 가 보면 뭘 해 보면 좋을까요?', 'What is $city like? What should I do if I visit?',
      ja: '$cityはどんな所ですか？行ったら何をするのがおすすめですか？', zh: '$city是个什么样的地方？去了应该做什么？', tw: '$city是個什麼樣的地方？去了應該做什麼？');
  static String get askHow => tr('우리 어떻게 연습할까요? 반은 제 언어로, 반은 당신 언어로 해 볼까요?', 'How should we practise? Half in my language, half in yours?',
      ja: 'どうやって練習しましょうか？半分は私の言語、半分はあなたの言語でどうですか？', zh: '我们怎么练习？一半用我的语言，一半用你的语言？', tw: '我們怎麼練習？一半用我的語言，一半用你的語言？');

  static String get talkLabel => tr('원하는 대화 방식', 'How I like to chat', ja: '希望する会話スタイル', zh: '我喜欢的聊天方式', tw: '我喜歡的聊天方式');
  static String talkName(String k) => switch (k) {
        'text' => tr('글로 대화', 'Text chat', ja: '文字で会話', zh: '文字聊天', tw: '文字聊天'),
        'voice' => tr('음성 메시지', 'Voice messages', ja: 'ボイスメッセージ', zh: '语音消息', tw: '語音訊息'),
        _ => tr('틀리면 고쳐 주세요', 'Please correct me', ja: '間違いは直してください', zh: '请纠正我的错误', tw: '請糾正我的錯誤'),
      };
  static String get fillTitle => tr('프로필을 조금 더 채워 볼까요?', 'Add a little more to your profile?', ja: 'プロフィールをもう少し書きませんか？', zh: '再完善一下个人资料？', tw: '再完善一下個人檔案？');
  static String get fillSub => tr('한 줄 소개와 원하는 대화 방식이 있으면 답을 받기 쉬워요.', 'A one-line intro and how you like to chat make people more likely to reply.',
      ja: 'ひとこと紹介と希望する会話スタイルがあると、返事をもらいやすくなります。', zh: '有一句简介和喜欢的聊天方式，更容易收到回复。', tw: '有一句簡介和喜歡的聊天方式，更容易收到回覆。');
  static String get fillGo => tr('프로필 채우기', 'Edit profile', ja: 'プロフィールを書く', zh: '完善资料', tw: '完善檔案');

  static String inviteText(String mine, String learning) => tr(
      '챗리쉬에서 같이 언어 교환해요! 저는 $mine를 쓰고 $learning를 배워요. https://chatlish.talkverse.uk',
      'Join me on Chatlish for language exchange! I speak $mine and I’m learning $learning. https://chatlish.talkverse.uk',
      ja: 'Chatlishで一緒に言語交換しませんか？私は$mineを話し、$learningを学んでいます。https://chatlish.talkverse.uk',
      zh: '来 Chatlish 一起语言交换吧！我说$mine，正在学$learning。https://chatlish.talkverse.uk',
      tw: '來 Chatlish 一起語言交換吧！我說$mine，正在學$learning。https://chatlish.talkverse.uk');

  static String get fixSave => tr('복습 카드에 담기', 'Save to review cards', ja: '復習カードに入れる', zh: '加入复习卡', tw: '加入複習卡');
  static String get fixSaved => tr('복습 카드에 담았어요', 'Saved to your review cards', ja: '復習カードに入れました', zh: '已加入复习卡', tw: '已加入複習卡');
  static String get fixSavedAlready => tr('이미 담은 카드예요', 'Already in your review cards', ja: 'すでに入っています', zh: '已经在复习卡里了', tw: '已經在複習卡裡了');
}
