# Chatlish 스토어 등록 초안 (2026-11-28)

콘솔에 그대로 붙여 넣을 글과 양식 답입니다. 양식 답은 `talkverse.uk/chatlish/privacy/` 의 표와 같아야 하므로, 기능을 바꾸면 여기와 그 문서를 같이 고칩니다. 심사 메모(영문)는 `STORE_REVIEW_NOTES.md`.

## 1. 기본 정보

회화 중심으로 쓴다(사용자 2026-11-29 "우리앱은 일단 회화중심이야 수험이 우선은 아냐"). 첫 출시는 AI 만(언어 교환은 서버에서 꺼져 있음) — 설명에 언어 교환을 적지 않는다.

| 항목 | 한국어 | English | 日本語 | 简体中文 | 繁體中文 |
|---|---|---|---|---|---|
| 앱 이름(30자) | Chatlish - AI 외국어 회화 | Chatlish - AI Language Chat | Chatlish - AI外国語会話 | Chatlish - AI外语口语 | Chatlish - AI外語會話 |
| 부제(App Store, 30자) | AI 친구와 대화하며 배우는 회화 | Just talk. Learn as you go. | AIフレンドと話して学ぶ会話 | 和AI朋友聊天学口语 | 和AI朋友聊天學會話 |
| 짧은 설명(Play, 80자) | 배우는 언어로만 말하는 AI 친구와 대화하고, 번역·추천 문장·리포트로 실력을 키우는 회화 앱 | Chat with AI friends who only speak the language you're learning. | 学習言語だけで話すAIフレンドと会話。翻訳・おすすめ文・レポートつき。 | 和只说目标语言的AI朋友聊天，附翻译、推荐句和学习报告。 | 和只說目標語言的AI朋友聊天，附翻譯、推薦句和學習報告。 |

| 항목 | 값 |
|---|---|
| 카테고리 | 교육 |
| 번들 ID / 패키지 | `com.talkverse.chatlish` |
| 구독 상품 | `chatlish_pro_monthly` · `chatlish_pro_yearly`(연간에 3일 무료 체험) — 두 스토어에 같은 이름 |
| 개인정보처리방침 | https://talkverse.uk/chatlish/privacy/ |
| 이용약관(EULA) | https://talkverse.uk/chatlish/terms/ |
| 지원·마케팅 URL | https://chatlish.talkverse.uk/ |
| 계정 삭제 URL(Play) | https://talkverse.uk/chatlish/delete/ |
| 아동 안전 표준 URL(Play) | https://talkverse.uk/chatlish/safety/ |
| 연락처 | talkverse.lab@gmail.com |

시험 이름(TOEIC·OPIc·IELTS·JLPT·HSK)은 상표라 제목·부제·키워드에 넣지 않는다. 설명 본문에 "대비 연습"으로만 쓴다.

키워드(App Store, 언어별 100자):

- 한국어: `영어회화,외국어,회화연습,AI친구,AI튜터,말하기,발음,일본어,중국어,스페인어,번역,플래시카드,영어공부`
- English: `language,speaking,conversation,AI tutor,chat,English,Korean,Japanese,Spanish,pronunciation,translate`
- 日本語: `英会話,外国語,会話練習,AI,チャット,スピーキング,発音,韓国語,中国語,翻訳,単語カード,英語学習`
- 简体中文: `英语口语,外语,口语练习,AI,聊天,发音,日语,韩语,翻译,单词卡,英语学习,对话`
- 繁體中文: `英語會話,外語,口說練習,AI,聊天,發音,日語,韓語,翻譯,單字卡,英語學習,對話`

## 2. 설명 (한국어)

```
그냥 대화하세요. 말하면서 늡니다.

Chatlish(챗리쉬)는 배우는 언어로만 말하는 AI 친구와 대화하며 회화를 익히는 앱입니다.

■ AI 친구와 대화
나라도 성격도 다른 AI 친구가 일상 이야기로 말을 겁니다. 글로 써도 되고 말로 해도 됩니다.

■ 막히면 추천 문장
다음에 할 말을 A2·B1·B2 세 단계로 보여 줍니다. 쓰다 만 글이 있으면 그 뜻으로 만들어 줍니다.

■ 말풍선마다 번역
모르는 문장은 눌러서 내 언어로 봅니다.

■ 음성 메시지와 발음 점수
마이크로 말하면 글로 바뀌어 대화에 들어가고, 얼마나 또렷하게 들렸는지 엄지로 알려 줍니다.

■ 학습 리포트
내가 쓴 문장 10개가 모이면 수준, 교정, 약점, 다음 연습을 정리해 줍니다.

■ 플래시카드
대화에서 나온 표현이 카드가 되어 간격을 두고 다시 나옵니다.

■ 필요할 때 코치와 수업
비즈니스·여행·면접 코치와 수준별 튜터가 한 가지씩 연습시키고 바로 채점합니다. 어학 시험 대비 연습 코치도 있습니다.

배울 수 있는 언어: 영어, 일본어, 중국어, 스페인어, 프랑스어, 독일어 등 50개 이상.
화면 언어: 한국어, 영어, 일본어, 중국어(간체·번체).

■ chatlish+ (구독)
기본 기능은 무료입니다. chatlish+ 는 추천 문장 전 단계와 리포트 무제한을 엽니다.
구독은 기간이 끝나기 24시간 전까지 해지하지 않으면 자동으로 갱신되며, 스토어의 구독 관리에서 언제든 해지할 수 있습니다.

AI 친구와 AI 코치는 사람이 아니며 답이 틀릴 수 있습니다. AI 와 나눈 대화 글은 앱의 품질을 높이는 데 쓰입니다(개인정보처리방침). 시험 이름은 각 권리자의 상표이고, 이 앱은 해당 기관과 관계가 없습니다.

이용약관 https://talkverse.uk/chatlish/terms/
개인정보처리방침 https://talkverse.uk/chatlish/privacy/
```

## 3. 설명 (영어·일본어·중국어)

### English

```
Just talk. Learn as you go.

Chatlish is a conversation app for language learners: you chat with AI friends who only speak the language you are learning.

• Talk with AI friends
Friends from different countries, each with their own personality, start everyday conversations with you. Type or speak.

• Stuck? Tap for a suggestion
See your next line at three levels (A2, B1, B2). If you have started typing, it builds on what you meant.

• Translate any message
Tap under a message to read it in your language.

• Voice messages with a pronunciation score
Speak into the microphone: your words go into the chat as text, with a thumbs-up or thumbs-down for how clearly you came across.

• Learning report
Every ten sentences you write become a report: your level, corrections, weak points and what to practise next.

• Flashcards
Expressions from your chats become cards that come back at spaced intervals.

• Lessons when you want them
Coaches for business, travel and interviews, and tutors by level, give you one thing to practise at a time and grade it on the spot. There are also practice coaches for well-known language tests.

Learn 50+ languages, including English, Japanese, Chinese, Korean, Spanish, French and German.
App languages: English, Korean, Japanese, Chinese (Simplified and Traditional).

• chatlish+ (subscription)
Core features are free. chatlish+ unlocks all suggestion levels and unlimited reports.
Subscriptions renew automatically unless cancelled at least 24 hours before the end of the period; cancel any time in your store's subscription settings.

AI friends and AI coaches are not real people and can be wrong. The text of your chats with AI is used to improve the quality of the app (see the Privacy Policy). Test names are trademarks of their owners; this app is not affiliated with them.

Terms https://talkverse.uk/chatlish/terms/
Privacy https://talkverse.uk/chatlish/privacy/
```

### 日本語

```
とにかく話そう。話すほど、身につく。

Chatlish(チャットリッシュ)は、学習中の言語だけで話すAIフレンドと会話しながら学ぶ会話アプリです。

■ AIフレンドと会話
国も性格もちがうAIフレンドが、日常の話題で話しかけてきます。文字でも声でもOK。

■ 困ったら おすすめ文
次に言うことを A2・B1・B2 の3段階で表示します。書きかけの文があれば、その意味で作ります。

■ どのメッセージも翻訳
わからない文はタップして自分の言語で読めます。

■ 音声メッセージと発音スコア
マイクに話すと文字になって会話に入り、どれだけはっきり聞き取れたかをサムズアップで表示します。

■ 学習レポート
自分で書いた文が10個たまると、レベル・添削・弱点・次の練習をまとめます。

■ フラッシュカード
会話に出てきた表現がカードになり、間隔をあけて復習できます。

■ 必要なときはコーチのレッスン
ビジネス・旅行・面接のコーチやレベル別チューターが、ひとつずつ練習させてその場で採点します。語学試験対策の練習コーチもいます。

学べる言語：英語、韓国語、中国語、スペイン語、フランス語、ドイツ語など50以上。
表示言語：日本語、英語、韓国語、中国語(簡体字・繁体字)。

■ chatlish+(サブスクリプション)
基本機能は無料です。chatlish+ では、おすすめ文の全レベルとレポート無制限が使えます。
期間終了の24時間前までに解約しない限り自動更新されます。ストアのサブスクリプション管理からいつでも解約できます。

AIフレンドとAIコーチは人間ではなく、回答が間違っていることがあります。AIとの会話文はアプリの品質向上に利用します(プライバシーポリシー参照)。試験名は各権利者の商標であり、本アプリは各団体と関係ありません。

利用規約 https://talkverse.uk/chatlish/terms/
プライバシーポリシー https://talkverse.uk/chatlish/privacy/
```

### 简体中文

```
开口聊就行，边聊边进步。

Chatlish 是一款口语应用：和只说你所学语言的 AI 朋友聊天，在对话中学会开口。

■ 和 AI 朋友聊天
来自不同国家、性格各异的 AI 朋友会用日常话题和你聊。打字、语音都可以。

■ 卡住了就点 推荐句
用 A2、B1、B2 三个级别给出你下一句可以说的话。如果你已经写了一半，会按你的意思来生成。

■ 每条消息都能翻译
看不懂的句子，点一下就能用你的语言阅读。

■ 语音消息和发音评分
对着麦克风说话，语音会转成文字进入对话，并用点赞或点踩告诉你说得是否清楚。

■ 学习报告
每写满 10 个句子，就会整理出你的水平、纠错、弱点和下一步练习。

■ 闪卡
对话中出现的表达会变成卡片，按间隔重复出现。

■ 需要时找教练上课
商务、旅行、面试教练和各级别导师，一次练一个要点，当场批改。也有语言考试备考练习教练。

可学语言：英语、日语、韩语、西班牙语、法语、德语等 50 多种。
界面语言：简体中文、繁体中文、英语、韩语、日语。

■ chatlish+（订阅）
基本功能免费。chatlish+ 可解锁全部级别的推荐句和无限次报告。
订阅会自动续订，除非在当前周期结束前至少 24 小时取消。可随时在商店的订阅管理中取消。

AI 朋友和 AI 教练不是真人，回答可能有误。你与 AI 的对话文字会用于提升应用质量（见隐私政策）。考试名称为各权利人的商标，本应用与相关机构无关。

使用条款 https://talkverse.uk/chatlish/terms/
隐私政策 https://talkverse.uk/chatlish/privacy/
```

### 繁體中文

```
開口聊就好，邊聊邊進步。

Chatlish 是一款會話 App：和只說你所學語言的 AI 朋友聊天，在對話中學會開口。

■ 和 AI 朋友聊天
來自不同國家、個性各異的 AI 朋友會用日常話題和你聊。打字、語音都可以。

■ 卡住了就點 推薦句
用 A2、B1、B2 三個等級列出你下一句可以說的話。如果你已經寫了一半，會依你的意思來產生。

■ 每則訊息都能翻譯
看不懂的句子，點一下就能用你的語言閱讀。

■ 語音訊息和發音評分
對著麥克風說話，語音會轉成文字進入對話，並用讚或倒讚告訴你說得是否清楚。

■ 學習報告
每寫滿 10 個句子，就會整理出你的程度、訂正、弱點和下一步練習。

■ 單字卡
對話中出現的表達會變成卡片，依間隔重複出現。

■ 需要時找教練上課
商務、旅遊、面試教練和各等級導師，一次練一個重點，當場批改。也有語言檢定備考練習教練。

可學語言：英語、日語、韓語、西班牙語、法語、德語等 50 多種。
介面語言：繁體中文、簡體中文、英語、韓語、日語。

■ chatlish+（訂閱）
基本功能免費。chatlish+ 可解鎖全部等級的推薦句和無限次報告。
訂閱會自動續訂，除非在目前週期結束前至少 24 小時取消。可隨時在商店的訂閱管理中取消。

AI 朋友和 AI 教練不是真人，回答可能有誤。你與 AI 的對話文字會用於提升 App 品質（見隱私權政策）。檢定名稱為各權利人的商標，本 App 與相關機構無關。

使用條款 https://talkverse.uk/chatlish/terms/
隱私權政策 https://talkverse.uk/chatlish/privacy/
```

## 4. Play 데이터 안전 양식

수집·공유 여부: **수집함 / 제3자와 공유 안 함**(처리 위탁은 "공유"가 아님). 전송 중 암호화: 예. 삭제 요청 방법 제공: 예(앱 안 + 웹).

| 데이터 유형 | 수집 | 필수/선택 | 목적 | 비고 |
|---|---|---|---|---|
| 기기 또는 기타 ID(익명 계정 번호) | 예 | 필수 | 앱 기능, 계정 관리, 사기 방지 | 가입·이메일 없음 |
| 대략적인 위치 | 예 | 선택 | 앱 기능 | 언어 교환에서 위치 공유를 켤 때만, 약 1km 구역 번호 |
| 정확한 위치 | 아니오 | | | 권한 선언 없음 |
| 이름(표시 이름) | 예 | 선택 | 앱 기능 | 언어 교환 프로필 |
| 기타 개인정보(생년월·언어·소개) | 예 | 선택 | 앱 기능, 안전 | 언어 교환 프로필 |
| 사진 | 예 | 선택 | 앱 기능 | 프로필 사진(성인만). 사진인증 사진은 저장하지 않음 → "일시적 처리" |
| 메시지(앱 내 메시지) | 예 | 필수 | 앱 기능, 분석(품질 개선) | **AI 와 나눈 대화 글은 품질 개선을 위해 계정 번호와 분리해 최대 1년 보관할 수 있음(2026-11-30 방침 개정)** — "일시적 처리"가 아니라 "수집"으로 답한다. 사람과의 대화(언어 교환, 지금 꺼짐)는 90일 |
| 음성 또는 사운드 녹음 | 예(일시적 처리) | 선택 | 앱 기능 | 받아쓴 뒤 폐기, 녹음은 기기에만 |
| 구매 내역 | 예 | 선택 | 앱 기능 | 구독 확인용 구매 토큰 |
| 앱 상호작용(사용 횟수) | 예 | 필수 | 분석, 앱 기능 | 계정별 하루 횟수만(내용 없음) |
| 연락처·캘린더·건강·금융·웹 기록 | 아니오 | | | |

광고 ID: 사용 안 함. 광고: 없음.

## 5. App Store 개인정보 "영양 성분표"

- 추적(Tracking): **아니오**
- 사용자에게 연결된 데이터: 사용자 ID(익명 계정), 구매 항목, 사용 데이터(제품 상호작용), 그리고 언어 교환을 쓸 때 이름·사진·대략적 위치·기타 사용자 콘텐츠(메시지)
- 사용자에게 연결되지 않은 데이터: 기타 사용자 콘텐츠(AI 대화 글 — 계정 번호와 분리해 보관, 목적 "앱 기능"과 "분석"), 오디오 데이터(받아쓰기용, 저장 안 함 → 수집으로 신고하지 않아도 됨)
- 목적은 "앱 기능"(사용 데이터와 AI 대화 글에 "분석" 추가). 민감 정보 아님: 본인 MBTI(선택, 대화 요청에만 실리고 서버에 따로 저장하지 않음)

## 6. 연령 등급 설문에서 답이 갈리는 곳

**첫 출시(AI 만, 언어 교환 꺼짐)**: 사용자 간 소통 = 아니오, 위치 공유 = 아니오로 답한다. 아래 표는 언어 교환을 켤 때의 답이고, 켜기 전에 설문을 고쳐 다시 낸다.

| 질문 | 답 | 근거 |
|---|---|---|
| 사용자 제작 콘텐츠 / 사용자 간 소통 | 예 | 언어 교환 채팅·프로필 |
| 제한 없는 웹 접근 | 아니오 | |
| 위치 공유 | 예(대략적, 선택) | 지도에 구역별 사람 수 |
| 성적 내용·노출 | 없음 | 사전 필터 + 신고, AI 는 거절 |
| 도박·약물·폭력 | 없음 | |
| 구매 | 예(구독) | |
| 생성형 AI 기능 | 예 | 답변 신고 기능 있음 |

타겟 연령(Play): 만 13세 미만 제외. 실제 최소 연령은 만 14세(약관). 등급이 18세 이상으로 나오면 청소년 구역(14~17세)을 꺼야 한다.

## 7. 베타 심사(TestFlight 외부 테스트) "테스트할 내용"

```
Chatlish is a language-learning app. No login is needed.

Please try:
1. Onboarding: pick your native language and the language you are learning.
2. "학습" tab > a coach: answer an exercise and check that feedback and the next exercise appear.
3. "대화" tab > an AI friend: send a text message, then hold the microphone and speak in the learning language. A thumbs-up / thumbs-down pronunciation indicator should appear under your message.
4. Tap "번역 보기" under an AI message.
5. "프로필" tab > 학습 리포트 (after writing 10 sentences).

Known limits in this build: subscriptions are not on sale yet (the button only records interest); the language-exchange list may be empty.
Contact: talkverse.lab@gmail.com
```

지인에게 보낼 한국어 안내:

```
챗리쉬 시험판입니다. 링크를 누르면 TestFlight 앱으로 설치됩니다.
가입 없이 바로 쓸 수 있어요. 코치 수업 한 번, AI 친구와 대화 열 문장, 마이크로 말하기(발음 점수)를 써 보시고
이상한 답이나 불편한 점을 알려 주세요. AI 답이 이상하면 말풍선 아래 깃발로 신고할 수 있습니다.
아직 결제는 열리지 않았습니다.
```

## 8. 스크린샷 목록(찍을 화면)

회화 중심 순서: 1. AI 친구 대화 + 번역 2. 대화 상대 목록(얼굴 사진) 3. 표현 사다리 4. 학습 리포트 5. 플래시카드 6. 코치 수업. 언어별(한·영·일·중)로 찍는다. **얼굴 사진(12-01 이후 그록)과 GB10(리포트 품질)이 돌아온 뒤에 찍을 것** — 지금 찍으면 풍경 그림과 2060 의 틀린 리포트가 들어간다. 크기: App Store 6.9형 1320×2868(또는 1290×2796), Play 는 긴 변이 짧은 변의 2배 이하(1242×2208).

하트·"매칭"·"만남" 문구가 보이는 화면은 쓰지 않는다. 언어 교환 화면을 넣는다면 목록 화면(언어 표시)만.

## 9. 법인 전환 때 바꿀 곳

- 스토어 판매자 이름·주소(조직 계정)
- `talkverse-uk/tools/build_chatlish_legal.py` 의 `BIZ_KO`·`BIZ_EN`(상호·대표·사업자번호·주소) + 통신판매업 신고번호 → 실행 후 배포
- 이 문서의 연락처
