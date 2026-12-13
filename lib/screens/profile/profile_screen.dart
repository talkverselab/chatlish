import '../chat/mbti_sheet.dart';
import '../../data/mock_data.dart';
import '../../services/people_service.dart';
import '../people/profile_edit_screen.dart';
import '../people/safety_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../search/seg_sheet.dart';
import '../../services/reminder_service.dart';
import '../tutorial/tutorial_screen.dart';
import '../../services/account_service.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../state/progress_state.dart';
import '../../widgets/two_pane.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'report_screen.dart';
import '../flashcards/flashcard_screen.dart';
import '../../services/flashcard_service.dart';
import '../../services/memory_service.dart';
import '../../services/photo_verify_service.dart';
import '../verify/photo_verify_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: Listenable.merge([appState, progress, account]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                Text(appState.displayName, style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 6),
            _meCard(context),
            const SizedBox(height: 16),
            _scoreCard(context),
            const SizedBox(height: 24),

            _sectionHeader(tr('학습 설정', 'Learning settings', ja: '学習設定', zh: '学习设置', tw: '學習設定')),
            _langRow(context, tr('모국어', 'Your language', ja: '母語', zh: '母语', tw: '母語'), appState.nativeLang, onTap: () => _pickNative(context)),
            _divider(),
            _langRow(context, tr('학습 언어', "Language you're learning", ja: '学習言語', zh: '学习语言', tw: '學習語言'), appState.targetLang, level: appState.level),
            _divider(),
            _prefRow(context, tr('학습 목표', 'Learning goals', ja: '学習目標', zh: '学习目标', tw: '學習目標'), appState.goals.isEmpty ? tr('미설정', 'Not set', ja: '未設定', zh: '未设置', tw: '未設定') : appState.goals.take(2).map(Mock.goalLabel).join(' · ')),
            _divider(),
            _prefRow(
              context,
              tr('내 MBTI', 'My MBTI', ja: '自分のMBTI', zh: '我的 MBTI', tw: '我的 MBTI'),
              appState.myMbti.isEmpty ? tr('미설정', 'Not set', ja: '未設定', zh: '未设置', tw: '未設定') : appState.myMbti,
              onTap: () async {
                final picked = await showMbtiSheet(context, current: appState.myMbti.isEmpty ? 'ENFP' : appState.myMbti);
                if (picked != null) appState.setMyMbti(picked);
              },
            ),
            _divider(),
            _prefRow(context, fs('about_me'), segSummary(), onTap: () => showSegSheet(context)),

            _divider(),
            AnimatedBuilder(
              animation: reminder,
              builder: (context, _) => _prefRow(
                context,
                tr('매일 대화 알림', 'Daily chat reminder', ja: '毎日の会話リマインダー', zh: '每日聊天提醒', tw: '每日聊天提醒', x: {'ar': 'تذكير يومي بالمحادثة', 'de': 'Tägliche Chat-Erinnerung', 'el': 'Καθημερινή υπενθύμιση συνομιλίας', 'es': 'Recordatorio diario de chat', 'fa': 'یادآور روزانهٔ گفتگو', 'fil': 'Araw-araw na paalala sa chat', 'fr': 'Rappel quotidien de discussion', 'hi': 'रोज़ाना चैट रिमाइंडर', 'hu': 'Napi csevegési emlékeztető', 'id': 'Pengingat obrolan harian', 'it': 'Promemoria chat giornaliero', 'pl': 'Codzienne przypomnienie o czacie', 'pt': 'Lembrete diário de conversa', 'ru': 'Ежедневное напоминание о чате', 'th': 'เตือนแชททุกวัน', 'tr': 'Günlük sohbet hatırlatıcısı', 'vi': 'Nhắc trò chuyện hằng ngày', 'kk': 'Күнделікті чат туралы еске салу', 'km': 'ការរំលឹកជជែកប្រចាំថ្ងៃ', 'lo': 'ແຈ້ງເຕືອນແຊັດປະຈຳວັນ', 'mn': 'Өдөр бүрийн чатын сануулга', 'ms': 'Peringatan sembang harian', 'my': 'နေ့စဉ် ချတ်သတိပေးချက်', 'nl': 'Dagelijkse chatherinnering', 'uz': 'Kundalik suhbat eslatmasi'}),
                reminder.on ? reminder.label : tr('꺼짐', 'Off', ja: 'オフ', zh: '关闭', tw: '關閉', x: {'ar': 'متوقف', 'de': 'Aus', 'el': 'Ανενεργό', 'es': 'Desactivado', 'fa': 'خاموش', 'fil': 'Naka-off', 'fr': 'Désactivé', 'hi': 'बंद', 'hu': 'Ki', 'id': 'Mati', 'it': 'Disattivato', 'pl': 'Wyłączone', 'pt': 'Desativado', 'ru': 'Выкл.', 'th': 'ปิด', 'tr': 'Kapalı', 'vi': 'Tắt', 'kk': 'Өшірулі', 'km': 'បិទ', 'lo': 'ປິດ', 'mn': 'Унтраалттай', 'ms': 'Padam', 'my': 'ပိတ်', 'nl': 'Uit', 'uz': 'Oʻchiq'}),
                onTap: () => _pickReminder(context),
              ),
            ),
            _divider(),
            _prefRow(context, tutorialRowLabel(), '', onTap: () => TutorialScreen.open(context)),

            const SizedBox(height: 26),

            _sectionHeader(tr('구독', 'Subscription', ja: 'サブスクリプション', zh: '订阅', tw: '訂閱')),
            _upgradeCard(context),
            const SizedBox(height: 4),
            _lockedRow(context, tr('AI 추천 문장 B2', 'AI suggested sentences B2', ja: 'AIおすすめ文 B2', zh: 'AI推荐句子 B2', tw: 'AI 推薦句子 B2', /*L10N*/ x: {'ar': 'جمل يقترحها AI بمستوى B2', 'de': 'AI-Satzvorschläge auf B2', 'el': 'Προτάσεις AI επιπέδου B2', 'es': 'Frases sugeridas por AI de nivel B2', 'fa': 'جمله‌های پیشنهادی AI در سطح B2', 'fil': 'Mga mungkahing pangungusap ng AI sa B2', 'fr': 'Phrases suggérées par l’AI niveau B2', 'hi': 'B2 स्तर के AI सुझाए वाक्य', 'hu': 'AI-javasolt mondatok B2 szinten', 'id': 'Kalimat saran AI level B2', 'it': 'Frasi suggerite dall’AI di livello B2', 'pl': 'Podpowiedzi AI na poziomie B2', 'pt': 'Frases sugeridas pela AI no nível B2', 'ru': 'Подсказки AI уровня B2', 'th': 'ประโยคแนะนำจาก AI ระดับ B2', 'tr': 'B2 düzeyinde AI cümle önerileri', 'vi': 'Câu gợi ý AI trình độ B2', 'kk': 'AI ұсынған сөйлемдер B2', 'km': 'ប្រយោគណែនាំពី AI កម្រិត B2', 'lo': 'ປະໂຫຍກແນະນຳຈາກ AI ລະດັບ B2', 'mn': 'AI-ийн санал болгосон өгүүлбэр B2', 'ms': 'Ayat cadangan AI B2', 'my': 'AI အကြံပြု ဝါကျများ B2', 'nl': 'AI-zinsuggesties B2', 'uz': 'AI tavsiya etgan gaplar B2'} /*END*/), tr('전 레벨 잠금 해제', 'All levels unlocked', ja: '全レベル解放', zh: '解锁全部级别', tw: '解鎖全部等級'), unlockAt: Tier.pro),
            _divider(),
            _lockedRow(context, tr('대화 리포트', 'Conversation reports', ja: '会話レポート', zh: '对话报告', tw: '對話報告'), tr('무제한 · 약점 전체', 'Unlimited · all weak points', ja: '無制限 · 弱点すべて', zh: '无限次 · 全部弱点', tw: '無限次 · 全部弱點'), unlockAt: Tier.pro),
            const SizedBox(height: 26),

            if (account.peopleEnabled) ...[
            _sectionHeader(tr('안전', 'Safety', ja: '安全', zh: '安全', tw: '安全')),
            _safetyRow(context),
            const SizedBox(height: 26),

            _menuRow(context, Icons.people_alt_outlined, tr('언어 친구 프로필', 'Language partner profile', ja: '言語パートナーのプロフィール', zh: '语伴资料', tw: '語言夥伴個人檔案'),
                people.hasProfile
                    ? tr('사람에게 보이는 내 프로필 · 사진 · 위치 설정', 'Your profile, photos, and location that people see',
                        ja: '他の人に表示されるプロフィール · 写真 · 位置の設定',
                        zh: '别人看到的我的资料 · 照片 · 位置设置',
                        tw: '別人看到的個人檔案 · 照片 · 位置設定')
                    : tr('사람과 언어를 교환하려면 프로필을 만들어요', 'Create a profile to exchange languages with people',
                        ja: '人と言語交換するにはプロフィールを作成しましょう',
                        zh: '创建资料，和真人交换语言',
                        tw: '建立個人檔案，和真人交換語言'),
                onTap: () => openScreen(context, (_) => const ProfileEditScreen()).then((_) => setState(() {}))),
            _divider(),
            _menuRow(context, Icons.shield_outlined, tr('안전 센터', 'Safety center', ja: '安全センター', zh: '安全中心', tw: '安全中心'), tr('이용 규칙 · 차단 목록 · 신고 내역', 'Rules · blocked list · your reports',
                ja: '利用ルール · ブロックリスト · 通報履歴',
                zh: '使用规则 · 屏蔽列表 · 举报记录',
                tw: '使用規則 · 封鎖名單 · 檢舉紀錄'),
                onTap: () => openScreen(context, (_) => const SafetyScreen())),
            _divider(),
            _menuRow(context, Icons.verified_user_outlined, tr('사진인증', 'Photo verification', ja: '写真認証', zh: '照片认证', tw: '照片認證'),
                photoVerify.verified
                    ? tr('인증됨 · 프로필 사진을 바꾸면 다시 인증해요', 'Verified · verify again if you change your profile photo',
                        ja: '認証済み · プロフィール写真を変えたら再認証が必要です',
                        zh: '已认证 · 更换头像后需重新认证',
                        tw: '已認證 · 更換大頭貼後需重新認證')
                    : photoVerify.inReview
                        ? tr('검토 중', 'In review', ja: '審査中', zh: '审核中', tw: '審核中')
                        : tr('프로필 사진이 본인인지 셀카로 확인 · 언어 교환에 필요해요',
                            'Confirm your profile photo is you with a selfie · needed for language exchange',
                                ja: 'プロフィール写真が本人かセルフィーで確認 · 言語交換に必要です',
                                zh: '用自拍确认头像是本人 · 语言交换需要',
                                tw: '用自拍確認大頭貼是本人 · 語言交換需要'),
                onTap: () => openScreen(context, (_) => const PhotoVerifyScreen()).then((_) => setState(() {}))),
            _divider(),
            ],
            _menuRow(context, Icons.bar_chart_rounded, tr('학습 리포트', 'Learning report', ja: '学習レポート', zh: '学习报告', tw: '學習報告'),
                tr('내 대화 분석 · 교정 · 약점 · 다음 연습', 'Chat analysis · corrections · weak points · what to practice next',
                    ja: '会話の分析 · 添削 · 弱点 · 次の練習',
                    zh: '对话分析 · 纠错 · 弱点 · 下一步练习',
                    tw: '對話分析 · 糾錯 · 弱點 · 下一步練習'),
                onTap: () => openScreen(context, (_) => const ReportScreen())),
            _divider(),
            _menuRow(context, Icons.style_rounded, tr('플래시카드', 'Flashcards', ja: 'フラッシュカード', zh: '闪卡', tw: '單字卡'),
                tr('대화에서 뽑힌 표현 복습 · 오늘 ${flashcards.due.length}장',
                    'Review expressions from your chats · ${flashcards.due.length} due today',
                        ja: '会話から抽出した表現を復習 · 今日 ${flashcards.due.length}枚',
                        zh: '复习对话中提取的表达 · 今天 ${flashcards.due.length} 张',
                        tw: '複習對話中擷取的表達 · 今天 ${flashcards.due.length} 張', /*L10N*/ x: {'ar': 'راجع تعابير من محادثاتك · ${flashcards.due.length} مستحقة اليوم', 'de': 'Ausdrücke aus deinen Chats wiederholen · ${flashcards.due.length} heute fällig', 'el': 'Επανάληψη εκφράσεων από τις συνομιλίες σου · ${flashcards.due.length} για σήμερα', 'es': 'Repasa expresiones de tus chats · ${flashcards.due.length} para hoy', 'fa': 'مرور عبارت‌های گفت‌وگوهایتان · ${flashcards.due.length} کارت برای امروز', 'fil': 'I-review ang mga expression mula sa mga chat mo · ${flashcards.due.length} ang due ngayon', 'fr': 'Révise les expressions de tes discussions · ${flashcards.due.length} à revoir aujourd’hui', 'hi': 'अपनी चैट के एक्सप्रेशन रिव्यू करें · आज ${flashcards.due.length} बाक़ी', 'hu': 'Ismételd át a beszélgetéseid kifejezéseit · ma ${flashcards.due.length} esedékes', 'id': 'Ulang ekspresi dari obrolanmu · ${flashcards.due.length} jatuh tempo hari ini', 'it': 'Ripassa le espressioni delle tue chat · ${flashcards.due.length} da fare oggi', 'pl': 'Powtarzaj wyrażenia ze swoich rozmów · na dziś: ${flashcards.due.length}', 'pt': 'Revise expressões das suas conversas · ${flashcards.due.length} para hoje', 'ru': 'Повторяй выражения из своих чатов · на сегодня: ${flashcards.due.length}', 'th': 'ทบทวนสำนวนจากแชตของคุณ · ครบกำหนดวันนี้ ${flashcards.due.length} ใบ', 'tr': 'Sohbetlerindeki ifadeleri tekrar et · bugün ${flashcards.due.length} kart', 'vi': 'Ôn các cách diễn đạt từ cuộc trò chuyện của bạn · ${flashcards.due.length} thẻ cần ôn hôm nay', 'kk': 'Чаттарыңыздағы тіркестерді қайталаңыз · бүгінге ${flashcards.due.length}', 'km': 'រំលឹកឃ្លាពីការជជែករបស់អ្នក · ថ្ងៃនេះ ${flashcards.due.length} សន្លឹក', 'lo': 'ທົບທວນສຳນວນຈາກແຊັດຂອງທ່ານ · ຄົບກຳນົດມື້ນີ້ ${flashcards.due.length} ໃບ', 'mn': 'Чатаасаа түүсэн хэллэгээ давтаарай · өнөөдөр ${flashcards.due.length} карт', 'ms': 'Ulang kaji ungkapan daripada sembang anda · ${flashcards.due.length} perlu diulang kaji hari ini', 'my': 'သင့်ချတ်များထဲက အသုံးအနှုန်းတွေ ပြန်လှန်ပါ · ဒီနေ့ ${flashcards.due.length} ကတ်', 'nl': 'Herhaal uitdrukkingen uit je chats · ${flashcards.due.length} voor vandaag', 'uz': 'Suhbatlaringizdagi iboralarni takrorlang · bugun ${flashcards.due.length} ta'} /*END*/),
                onTap: () => openScreen(context, (_) => const FlashcardScreen()).then((_) => setState(() {}))),
            _divider(),
            _menuRow(context, Icons.psychology_alt_outlined, tr('AI 친구의 기억', "AI friend's memory", ja: 'AIフレンドの記憶', zh: 'AI朋友的记忆', tw: 'AI朋友的記憶'),
                chatMemory.isEmpty
                    ? tr('아직 기억한 내용이 없어요', 'Nothing remembered yet', ja: 'まだ覚えていることはありません', zh: '还没有记住任何内容', tw: '還沒有記住任何內容', /*L10N*/ x: {'ar': 'لا يوجد ما يتذكره بعد', 'de': 'Noch nichts gemerkt', 'el': 'Δεν θυμάται τίποτα ακόμα', 'es': 'Todavía no recuerda nada', 'fa': 'هنوز چیزی به خاطر سپرده نشده', 'fil': 'Wala pang naaalala', 'fr': 'Rien de mémorisé pour l\'instant', 'hi': 'अभी तक कुछ याद नहीं किया गया', 'hu': 'Még nincs megjegyzett adat', 'id': 'Belum ada yang diingat', 'it': 'Ancora nulla da ricordare', 'pl': 'Nic jeszcze nie zapamiętano', 'pt': 'Nada lembrado ainda', 'ru': 'Пока ничего не запомнено', 'th': 'ยังไม่มีสิ่งที่จำไว้', 'tr': 'Henüz hatırlanan bir şey yok', 'vi': 'Chưa ghi nhớ điều gì', 'kk': 'Әзірге ештеңе есте сақталмаған', 'km': 'មិនទាន់មានអ្វីដែលបានចងចាំទេ', 'lo': 'ຍັງບໍ່ທັນໄດ້ຈື່ຫຍັງເທື່ອ', 'mn': 'Одоогоор санасан зүйл алга', 'ms': 'Belum ada apa-apa yang diingati', 'my': 'မှတ်ထားတာ မရှိသေးပါ', 'nl': 'Nog niets onthouden', 'uz': 'Hali hech narsa eslab qolinmagan'} /*END*/)
                    : tr('나에 대해 {n}가지를 기억해요', chatMemory.count == 1 ? 'Remembers 1 thing about you' : 'Remembers {n} things about you', ja: 'あなたについて{n}件覚えています', zh: '记住了关于你的 {n} 件事', tw: '記得關於你的 {n} 件事', /*L10N*/ x: {'ar': 'أشياء يتذكرها عنك: {n}', 'de': 'Gemerkte Dinge über dich: {n}', 'el': 'Πράγματα που θυμάται για εσάς: {n}', 'es': 'Cosas que recuerda de ti: {n}', 'fa': '{n} چیز درباره شما را به خاطر دارد', 'fil': 'Naaalala ang {n} bagay tungkol sa iyo', 'fr': 'Éléments mémorisés sur vous : {n}', 'hi': 'आपके बारे में याद की गई बातें: {n}', 'hu': '{n} dolgot jegyzett meg rólad', 'id': 'Mengingat {n} hal tentangmu', 'it': 'Cose che ricorda di te: {n}', 'pl': 'Zapamiętane rzeczy o Tobie: {n}', 'pt': 'Coisas que lembra sobre você: {n}', 'ru': 'Запомнено о вас: {n}', 'th': 'จำเรื่องของคุณไว้ {n} อย่าง', 'tr': 'Senin hakkında {n} şey hatırlıyor', 'vi': 'Ghi nhớ {n} điều về bạn'} /*END*/).replaceAll('{n}', '${chatMemory.count}'),
                onTap: _showMemory),
            const SizedBox(height: 26),

            _sectionHeader(tr('약관 · 계정', 'Terms · account', ja: '規約 · アカウント', zh: '条款 · 账号', tw: '條款 · 帳號')),
            _menuRow(context, Icons.description_outlined, tr('이용약관', 'Terms of service', ja: '利用規約', zh: '服务条款', tw: '服務條款'), tr('AI 기능 안내 · 구독 · 이용 규칙', 'AI features · subscription · rules',
                ja: 'AI機能のご案内 · サブスクリプション · 利用ルール',
                zh: 'AI功能说明 · 订阅 · 使用规则',
                tw: 'AI 功能說明 · 訂閱 · 使用規則'),
                onTap: () => _open('terms')),
            _divider(),
            _menuRow(context, Icons.lock_outline_rounded, tr('개인정보처리방침', 'Privacy policy', ja: 'プライバシーポリシー', zh: '隐私政策', tw: '隱私權政策'), tr('무엇을 처리하고 어디에 저장하는지', 'What we process and where it is stored',
                ja: '処理する情報と保存場所',
                zh: '我们处理哪些数据、存放在哪里',
                tw: '我們處理哪些資料、存放在哪裡'),
                onTap: () => _open('privacy')),
            _divider(),
            if (account.peopleEnabled) ...[
            _menuRow(context, Icons.groups_outlined, tr('커뮤니티 가이드', 'Community guidelines', ja: 'コミュニティガイドライン', zh: '社区准则', tw: '社群守則'),
                tr('언어 교환에서 지킬 것 · 나를 지키는 방법', 'Rules for language exchange · how to stay safe',
                    ja: '言語交換で守ること · 自分を守る方法',
                    zh: '语言交换须知 · 保护自己的方法',
                    tw: '語言交換須知 · 保護自己的方法'),
                onTap: () => _open('guidelines')),
            _divider(),
            ],
            _menuRow(context, Icons.child_care_outlined, tr('아동 안전 기준', 'Child safety standards', ja: '児童の安全基準', zh: '儿童安全标准', tw: '兒童安全標準'), tr('미성년자 보호 원칙 · 신고 방법', 'How we protect minors · how to report',
                ja: '未成年者保護の方針 · 通報方法',
                zh: '未成年人保护原则 · 举报方式',
                tw: '未成年人保護原則 · 檢舉方式'),
                onTap: () => _open('safety')),
            _divider(),
            _menuRow(context, Icons.delete_outline_rounded, tr('계정 삭제', 'Delete account', ja: 'アカウント削除', zh: '删除账号', tw: '刪除帳號'),
                tr('서버와 이 폰의 내 자료를 모두 지워요 · 되돌릴 수 없어요', "Erases all your data on the server and this phone · can't be undone",
                    ja: 'サーバーとこのスマホのあなたのデータをすべて削除します · 元に戻せません',
                    zh: '删除服务器和这部手机上的你的所有数据 · 无法恢复',
                    tw: '刪除伺服器和這支手機上的你的所有資料 · 無法復原'),
                onTap: _deleteAccount),
            const SizedBox(height: 18),
            Center(
              child: Text(
                  '${tr('AI 코치와 AI 친구는 사람이 아니며 답이 틀릴 수 있어요.', 'AI coaches and AI friends are not people, and their answers can be wrong.', ja: 'AIコーチとAIフレンドは人間ではなく、答えが間違っていることがあります。', zh: 'AI教练和AI朋友不是真人，回答可能有误。', tw: 'AI教練和AI朋友不是真人，回答可能有誤。')}\n'
                  '${account.id == null ? '' : tr('계정 번호 ${account.id} · ', 'Account no. ${account.id} · ', ja: 'アカウント番号 ${account.id} · ', zh: '账号编号 ${account.id} · ', tw: '帳號編號 ${account.id} · ', /*L10N*/ x: {'ar': 'رقم الحساب ${account.id} · ', 'de': 'Konto-Nr. ${account.id} · ', 'el': 'Αρ. λογαριασμού ${account.id} · ', 'es': 'Cuenta n.º ${account.id} · ', 'fa': 'شمارهٔ حساب ${account.id} · ', 'fil': 'Account no. ${account.id} · ', 'fr': 'Compte n° ${account.id} · ', 'hi': 'अकाउंट नं. ${account.id} · ', 'hu': 'Fiókszám: ${account.id} · ', 'id': 'No. akun ${account.id} · ', 'it': 'Account n. ${account.id} · ', 'pl': 'Konto nr ${account.id} · ', 'pt': 'Conta nº ${account.id} · ', 'ru': 'Аккаунт № ${account.id} · ', 'th': 'บัญชีเลขที่ ${account.id} · ', 'tr': 'Hesap no. ${account.id} · ', 'vi': 'Số tài khoản ${account.id} · ', 'kk': 'Аккаунт № ${account.id} · ', 'km': 'គណនីលេខ ${account.id} · ', 'lo': 'ບັນຊີເລກທີ ${account.id} · ', 'mn': 'Бүртгэлийн дугаар ${account.id} · ', 'ms': 'No. akaun ${account.id} · ', 'my': 'အကောင့်နံပါတ် ${account.id} · ', 'nl': 'Accountnr. ${account.id} · ', 'uz': 'Hisob raqami ${account.id} · '} /*END*/)}Chatlish',
                  textAlign: TextAlign.center,
                  style: AppType.micro.copyWith(color: AppColors.inkFaint, height: 1.6)),
            ),
          ],
        ),
      ),
    );
  }

  // ---- header card ----
  Widget _meCard(BuildContext context) {
    return Tappable(
      scale: 0.99,
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 74,
                height: 74,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: AppColors.brandSunset)),
                child: Text(appState.displayName.isEmpty ? '?' : appState.displayName.characters.first.toUpperCase(),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: AppColors.brandSunset), shape: BoxShape.circle),
                    child: const Icon(Icons.edit_rounded, color: Colors.white, size: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appState.displayName, style: AppType.serif(20)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    LangFlag(lang: appState.nativeLang, size: 20),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_right_alt_rounded, size: 16, color: AppColors.inkFaint),
                    const SizedBox(width: 6),
                    LangFlag(lang: appState.targetLang, size: 20),
                    const SizedBox(width: 8),
                    Tag(text: appState.level, color: AppColors.teal),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }

  /// "학습→사용→점수→동기" 닫힌 루프(메모 01)의 점수 표면 — 프로필 상단 상시 노출.
  Widget _scoreCard(BuildContext context) {
    return Tappable(
      scale: 0.99,
      onTap: () => openScreen(context, (_) => const ReportScreen()),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          children: [
            _scoreStat(tr('학습 점수', 'Learning score', ja: '学習スコア', zh: '学习分数', tw: '學習分數'), '${progress.learnPoints}', AppColors.teal),
            _scoreDivider(),
            _scoreStat(tr('실전 점수', 'Real-use score', ja: '実践スコア', zh: '实战分数', tw: '實戰分數'), '${progress.usePoints}', AppColors.coral),
            _scoreDivider(),
            _scoreStat(tr('연속 학습', 'Streak', ja: '連続学習', zh: '连续学习', tw: '連續學習'),
                tr('${progress.streakDays}일', progress.streakDays == 1 ? '1 day' : '${progress.streakDays} days', ja: '${progress.streakDays}日', zh: '${progress.streakDays}天', tw: '${progress.streakDays}天'), AppColors.indigo),
            const SizedBox(width: 6),
            Tag(text: progress.tier.label, color: AppColors.purple),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _scoreStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppType.serif(18, color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppType.micro),
        ],
      ),
    );
  }

  Widget _scoreDivider() => Container(width: 1, height: 28, color: AppColors.lineSoft);

  // ---- building blocks ----
  Widget _sectionHeader(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Eyebrow(t),
      );

  Widget _divider() => Divider(height: 1, color: AppColors.lineSoft);

  Widget _prefRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
    bool dealbreaker = false,
    String? trailingBadge,
    VoidCallback? onTap,
  }) {
    return Tappable(
      scale: 0.995,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            if (dealbreaker)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text(tr('필수', 'Required', ja: '必須', zh: '必填', tw: '必填'), style: AppType.micro.copyWith(color: AppColors.purple)),
              ),
            if (trailingBadge != null) ...[
              Tag(text: trailingBadge, color: AppColors.teal),
              const SizedBox(width: 8),
            ],
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: valueColor ?? AppColors.inkFaint)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  /// 매일 대화 알림: 시각을 고르면 켜지고, 켜져 있을 때 다시 누르면 끄기·시각 바꾸기를 고른다.
  Future<void> _pickReminder(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (reminder.on) {
      final act = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.white,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(leading: const Icon(Icons.schedule_rounded), title: Text(reminder.label), onTap: () => Navigator.pop(ctx, 'time')),
            ListTile(
                leading: const Icon(Icons.notifications_off_outlined),
                title: Text(tr('꺼짐', 'Off', ja: 'オフ', zh: '关闭', tw: '關閉', x: {'ar': 'متوقف', 'de': 'Aus', 'el': 'Ανενεργό', 'es': 'Desactivado', 'fa': 'خاموش', 'fil': 'Naka-off', 'fr': 'Désactivé', 'hi': 'बंद', 'hu': 'Ki', 'id': 'Mati', 'it': 'Disattivato', 'pl': 'Wyłączone', 'pt': 'Desativado', 'ru': 'Выкл.', 'th': 'ปิด', 'tr': 'Kapalı', 'vi': 'Tắt', 'kk': 'Өшірулі', 'km': 'បិទ', 'lo': 'ປິດ', 'mn': 'Унтраалттай', 'ms': 'Padam', 'my': 'ပိတ်', 'nl': 'Uit', 'uz': 'Oʻchiq'})),
                onTap: () => Navigator.pop(ctx, 'off')),
          ]),
        ),
      );
      if (act == 'off') return reminder.disable();
      if (act != 'time') return;
    }
    if (!context.mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute));
    if (t == null) return;
    final ok = await reminder.enable(t.hour * 60 + t.minute,
        title: 'Chatlish',
        body: tr('오늘도 한마디 나눠 볼까요?', 'Time for today’s chat — say a few lines!', ja: '今日もひとこと話してみませんか?', zh: '今天也来聊几句吧!', tw: '今天也來聊幾句吧!', x: {'ar': 'حان وقت محادثة اليوم — قل بضع جمل!', 'de': 'Zeit für den heutigen Chat – sag ein paar Sätze!', 'el': 'Ώρα για τη σημερινή συνομιλία — πες λίγα λόγια!', 'es': 'Es hora del chat de hoy: ¡di unas frases!', 'fa': 'وقت گفتگوی امروز است — چند جمله بگویید!', 'fil': 'Oras na para sa chat ngayong araw — magsabi ng ilang linya!', 'fr': 'C’est l’heure de la discussion du jour — dites quelques phrases !', 'hi': 'आज की चैट का समय हो गया — कुछ वाक्य बोलिए!', 'hu': 'Itt az ideje a mai csevegésnek – mondj pár mondatot!', 'id': 'Saatnya obrolan hari ini — ucapkan beberapa kalimat!', 'it': 'È ora della chat di oggi: di’ qualche frase!', 'pl': 'Czas na dzisiejszą rozmowę — powiedz kilka zdań!', 'pt': 'Hora da conversa de hoje — diga algumas frases!', 'ru': 'Время для сегодняшнего чата — скажите пару фраз!', 'th': 'ได้เวลาแชทของวันนี้แล้ว — พูดสักสองสามประโยค!', 'tr': 'Bugünün sohbet zamanı — birkaç cümle söyle!', 'vi': 'Đến giờ trò chuyện hôm nay — hãy nói vài câu!', 'kk': 'Бүгінгі чаттың уақыты келді — бір-екі ауыз сөз жазыңыз!', 'km': 'ដល់ពេលជជែកថ្ងៃនេះហើយ — និយាយពីរបីប្រយោគទៅ!', 'lo': 'ຮອດເວລາແຊັດຂອງມື້ນີ້ແລ້ວ — ມາລົມກັນຈັກສອງສາມປະໂຫຍກ!', 'mn': 'Өнөөдрийн чатын цаг боллоо — хэдэн үг солилцоорой!', 'ms': 'Masa untuk sembang hari ini — jom berbual sepatah dua!', 'my': 'ဒီနေ့ ချတ်ချိန်ရောက်ပါပြီ — စကားအနည်းငယ် ပြောလိုက်ပါ!', 'nl': 'Tijd voor je chat van vandaag — zeg een paar zinnen!', 'uz': 'Bugungi suhbat vaqti keldi — bir-ikki ogʻiz gaplashing!'}));
    if (!ok) {
      messenger.showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('폰 설정에서 알림을 허용해 주세요', 'Allow notifications in Settings', ja: '設定で通知を許可してください', zh: '请在设置中允许通知', tw: '請在設定中允許通知', x: {'ar': 'اسمح بالإشعارات من إعدادات الهاتف', 'de': 'Erlaube Mitteilungen in den Einstellungen', 'el': 'Επίτρεψε τις ειδοποιήσεις στις ρυθμίσεις', 'es': 'Permite las notificaciones en Ajustes', 'fa': 'اعلان‌ها را در تنظیمات گوشی مجاز کنید', 'fil': 'Payagan ang mga notification sa Settings', 'fr': 'Autorisez les notifications dans les réglages', 'hi': 'फ़ोन की सेटिंग में सूचनाओं की अनुमति दें', 'hu': 'Engedélyezd az értesítéseket a beállításokban', 'id': 'Izinkan notifikasi di Pengaturan', 'it': 'Consenti le notifiche nelle impostazioni', 'pl': 'Zezwól na powiadomienia w ustawieniach', 'pt': 'Permita as notificações nos Ajustes', 'ru': 'Разрешите уведомления в настройках', 'th': 'อนุญาตการแจ้งเตือนในการตั้งค่า', 'tr': 'Ayarlardan bildirimlere izin verin', 'vi': 'Hãy cho phép thông báo trong Cài đặt', 'kk': 'Баптауларда хабарландыруларға рұқсат беріңіз', 'km': 'អនុញ្ញាតការជូនដំណឹងក្នុងការកំណត់', 'lo': 'ອະນຸຍາດການແຈ້ງເຕືອນໃນການຕັ້ງຄ່າ', 'mn': 'Тохиргооноос мэдэгдлийг зөвшөөрнө үү', 'ms': 'Benarkan pemberitahuan dalam Tetapan', 'my': 'ဆက်တင်များမှာ အသိပေးချက်များကို ခွင့်ပြုပါ', 'nl': 'Sta meldingen toe in Instellingen', 'uz': 'Sozlamalarda bildirishnomalarga ruxsat bering'}))));
    }
  }

  /// 모국어(= 화면 언어) 바꾸기(2026-12-10). 학습 언어와 같은 것은 고를 수 없다.
  Future<void> _pickNative(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.7,
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 10),
            children: [
              for (final l in Language.all)
                if (l.code != appState.targetLang)
                  ListTile(
                    leading: LangFlag(lang: l.code, size: 24),
                    title: Text(l.native, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                    trailing: l.code == appState.nativeLang ? const Icon(Icons.check_rounded, color: AppColors.teal) : null,
                    onTap: () => Navigator.pop(ctx, l.code),
                  ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && picked != appState.nativeLang) appState.setNative(picked);
  }

  Widget _langRow(BuildContext context, String label, String lang, {String? level, VoidCallback? onTap}) {
    return Tappable(
      scale: 0.995,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            Text(Language.byCode(lang).native, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.inkSoft)),
            const SizedBox(width: 8),
            LangFlag(lang: lang, size: 22),
            if (level != null) ...[
              const SizedBox(width: 8),
              Tag(text: level, color: AppColors.teal),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _toggleRow(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
          Switch(value: value, activeThumbColor: AppColors.ink, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _upgradeCard(BuildContext context) {
    final t = progress.tier;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.purpleSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Tappable(
            onTap: () => showUpgradeSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(30)),
              child: Text(t == Tier.free ? tr('구독하기', 'Upgrade', ja: 'アップグレード', zh: '升级', tw: '升級') : t.label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.purple)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
                t == Tier.free
                    ? tr('chatlish+ 로 AI 추천 문장 전 단계와 리포트 무제한을 열어요',
                        'Get chatlish+ to unlock every level of AI suggested sentences and unlimited reports',
                        ja: 'chatlish+ でAIおすすめ文の全レベルとレポート無制限を解放しましょう',
                        zh: '开通 chatlish+，解锁全部级别的 AI 推荐句子和无限次报告',
                        tw: '開通 chatlish+，解鎖全部等級的 AI 推薦句子和無限次報告')
                    : tr('현재 ${t.label} 플랜 — ${t.price}/월 · 플랜 변경은 여기서',
                        "You're on ${t.label} — ${t.price}/mo · change your plan here",
                        ja: '現在 ${t.label} プラン — ${t.price}/月 · プランの変更はこちら',
                        zh: '当前为 ${t.label} 方案 — ${t.price}/月 · 在这里更改方案',
                        tw: '目前為 ${t.label} 方案 — ${t.price}/月 · 在這裡變更方案', /*L10N*/ x: {'ar': 'أنت على ${t.label} — ${t.price}/شهريًا · غيّر خطتك من هنا', 'de': 'Du nutzt ${t.label} — ${t.price}/Monat · hier kannst du deinen Tarif ändern', 'el': 'Έχεις το ${t.label} — ${t.price}/μήνα · άλλαξε το πρόγραμμά σου εδώ', 'es': 'Tienes ${t.label} — ${t.price}/mes · cambia tu plan aquí', 'fa': 'طرح شما ${t.label} است — ماهی ${t.price} · طرحتان را از اینجا تغییر دهید', 'fil': 'Naka-${t.label} ka — ${t.price}/buwan · palitan ang plan mo rito', 'fr': 'Tu as ${t.label} — ${t.price}/mois · change d’offre ici', 'hi': 'आप ${t.label} पर हैं — ${t.price}/माह · यहाँ अपना प्लान बदलें', 'hu': 'Jelenlegi csomagod: ${t.label} — ${t.price}/hó · itt módosíthatod', 'id': 'Kamu memakai ${t.label} — ${t.price}/bln · ubah paketmu di sini', 'it': 'Hai ${t.label} — ${t.price}/mese · cambia piano qui', 'pl': 'Masz plan ${t.label} — ${t.price}/mies. · tutaj zmienisz plan', 'pt': 'Você está no ${t.label} — ${t.price}/mês · mude seu plano aqui', 'ru': 'У тебя ${t.label} — ${t.price}/мес. · изменить план можно здесь', 'th': 'คุณใช้ ${t.label} อยู่ — ${t.price}/เดือน · เปลี่ยนแพ็กเกจได้ที่นี่', 'tr': 'Planın: ${t.label} — aylık ${t.price} · planını buradan değiştir', 'vi': 'Bạn đang dùng ${t.label} — ${t.price}/tháng · đổi gói tại đây', 'kk': 'Сізде ${t.label} — айына ${t.price} · тарифті осы жерде өзгертуге болады', 'km': 'អ្នកកំពុងប្រើ ${t.label} — ${t.price}/ខែ · ប្ដូរគម្រោងនៅទីនេះ', 'lo': 'ທ່ານໃຊ້ ${t.label} ຢູ່ — ${t.price}/ເດືອນ · ປ່ຽນແພັກເກັດໄດ້ຢູ່ບ່ອນນີ້', 'mn': 'Та ${t.label} багцтай — сард ${t.price} · багцаа эндээс солино', 'ms': 'Anda menggunakan ${t.label} — ${t.price}/bln · tukar pelan anda di sini', 'my': 'သင် ${t.label} သုံးနေပါတယ် — ${t.price}/လ · အစီအစဉ်ကို ဒီမှာ ပြောင်းပါ', 'nl': 'Je hebt ${t.label} — ${t.price}/mnd · wijzig hier je abonnement', 'uz': 'Tarifingiz: ${t.label} — ${t.price}/oy · tarifni shu yerda oʻzgartiring'} /*END*/),
                style: const TextStyle(fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w500, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }

  Widget _lockedRow(BuildContext context, String label, String value, {Tier? unlockAt}) {
    final unlocked = unlockAt != null && progress.tier.atLeast(unlockAt);
    return Tappable(
      scale: 0.995,
      onTap: unlocked ? null : () => showUpgradeSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.inkFaint)),
            const SizedBox(width: 8),
            Icon(unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                color: unlocked ? AppColors.teal : AppColors.inkFaint, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _safetyRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.ink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('커뮤니티 안전', 'Community safety', ja: 'コミュニティの安全', zh: '社区安全', tw: '社群安全'), style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(
                    tr('대화 첫 3일 연락처 가림 · 신고 · 차단 · 무관용 정책',
                        'Contact info hidden for the first 3 days · report · block · zero tolerance',
                            ja: '会話の最初の3日間は連絡先を非表示 · 通報 · ブロック · ゼロトレランス',
                            zh: '对话前 3 天隐藏联系方式 · 举报 · 屏蔽 · 零容忍',
                            tw: '對話前 3 天隱藏聯絡方式 · 檢舉 · 封鎖 · 零容忍'),
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }

  Future<void> _open(String page) async {
    final ok = await launchUrl(Uri.parse('https://talkverse.uk/chatlish/$page/'), mode: LaunchMode.externalApplication)
        .catchError((_) => false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating, content: Text(tr('talkverse.uk/chatlish/$page 를 브라우저에서 열어 주세요', 'Please open talkverse.uk/chatlish/$page in your browser',
              ja: 'ブラウザで talkverse.uk/chatlish/$page を開いてください',
              zh: '请在浏览器中打开 talkverse.uk/chatlish/$page',
              tw: '請在瀏覽器中開啟 talkverse.uk/chatlish/$page', /*L10N*/ x: {'ar': 'يُرجى فتح talkverse.uk/chatlish/$page في متصفحك', 'de': 'Bitte öffne talkverse.uk/chatlish/$page in deinem Browser', 'el': 'Άνοιξε το talkverse.uk/chatlish/$page στον browser σου', 'es': 'Abre talkverse.uk/chatlish/$page en tu navegador', 'fa': 'لطفاً talkverse.uk/chatlish/$page را در مرورگرتان باز کنید', 'fil': 'Pakibuksan ang talkverse.uk/chatlish/$page sa browser mo', 'fr': 'Ouvre talkverse.uk/chatlish/$page dans ton navigateur', 'hi': 'कृपया अपने ब्राउज़र में talkverse.uk/chatlish/$page खोलें', 'hu': 'Nyisd meg a böngésződben: talkverse.uk/chatlish/$page', 'id': 'Buka talkverse.uk/chatlish/$page di browsermu', 'it': 'Apri talkverse.uk/chatlish/$page nel browser', 'pl': 'Otwórz talkverse.uk/chatlish/$page w przeglądarce', 'pt': 'Abra talkverse.uk/chatlish/$page no seu navegador', 'ru': 'Открой в браузере talkverse.uk/chatlish/$page', 'th': 'โปรดเปิด talkverse.uk/chatlish/$page ในเบราว์เซอร์', 'tr': 'Lütfen tarayıcında talkverse.uk/chatlish/$page adresini aç', 'vi': 'Bạn vui lòng mở talkverse.uk/chatlish/$page trong trình duyệt', 'kk': 'Браузерде talkverse.uk/chatlish/$page бетін ашыңыз', 'km': 'សូមបើក talkverse.uk/chatlish/$page ក្នុងកម្មវិធីរុករករបស់អ្នក', 'lo': 'ກະລຸນາເປີດ talkverse.uk/chatlish/$page ໃນບຣາວເຊີ', 'mn': 'Хөтчөөрөө talkverse.uk/chatlish/$page хаягийг нээнэ үү', 'ms': 'Sila buka talkverse.uk/chatlish/$page dalam pelayar anda', 'my': 'talkverse.uk/chatlish/$page ကို သင့်ဘရောက်ဇာမှာ ဖွင့်ပါ', 'nl': 'Open talkverse.uk/chatlish/$page in je browser', 'uz': 'Brauzeringizda talkverse.uk/chatlish/$page manzilini oching'} /*END*/))));
    }
  }

  Future<void> _deleteAccount() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('계정을 삭제할까요?', 'Delete your account?', ja: 'アカウントを削除しますか？', zh: '要删除账号吗？', tw: '要刪除帳號嗎？')),
        content: Text(tr(
            '삭제되는 것\n'
                '• 서버: 계정과 사용 기록\n'
                '• 이 폰: AI 대화 기록과 기억, 복습 카드, 학습 리포트, 설정\n\n'
                '되돌릴 수 없어요. 구독 중이라면 스토어에서 따로 해지해야 해요.',
            'What gets deleted\n'
                '• Server: your account and usage records\n'
                '• This phone: AI chat history and memory, review cards, learning reports, settings\n\n'
                "This can't be undone. If you have a subscription, cancel it separately in the store.",
                    ja: '削除されるもの\n• サーバー：アカウントと利用記録\n• このスマホ：AIとの会話履歴と記憶、復習カード、学習レポート、設定\n\n元に戻せません。サブスクリプション中の場合は、ストアで別途解約してください。',
                    zh: '将删除的内容\n• 服务器：账号和使用记录\n• 这部手机：AI 对话记录和记忆、复习卡片、学习报告、设置\n\n无法恢复。如果正在订阅，请另外在商店中取消。',
                    tw: '將刪除的內容\n• 伺服器：帳號和使用紀錄\n• 這支手機：AI 對話紀錄和記憶、複習卡片、學習報告、設定\n\n無法復原。如果正在訂閱，請另外到商店取消。')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('삭제', 'Delete', ja: '削除', zh: '删除', tw: '刪除'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    showDialog<void>(
        context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    var ok = true;
    try {
      await account.deleteAccount();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('삭제하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요.',
              "We couldn't delete your account. Check your connection and try again.",
                  ja: '削除できませんでした。インターネット接続を確認して、もう一度お試しください。',
                  zh: '删除失败。请检查网络连接后重试。',
                  tw: '刪除失敗。請檢查網路連線後再試一次。'))));
      return;
    }
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const _DeletedScreen()), (_) => false);
  }

  /// AI 친구가 기억하는 내용 보기 + 전부 지우기(대화 이력 포함).
  Future<void> _showMemory() async {
    final wipe = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('AI 친구의 기억', "AI friend's memory", ja: 'AIフレンドの記憶', zh: 'AI朋友的记忆', tw: 'AI朋友的記憶')),
        content: SingleChildScrollView(
          child: Text(chatMemory.isEmpty
              ? tr('아직 기억한 내용이 없어요.\n대화를 나누고 방을 나가면 AI 친구가 나에 대해 알게 된 것을 짧게 적어 둬요.',
                  'Nothing remembered yet.\nAfter you chat and leave the room, your AI friend jots down a few things it learned about you.',
                      ja: 'まだ記憶した内容はありません。\n会話してルームを出ると、AIフレンドがあなたについて知ったことを短くメモします。',
                      zh: '还没有记住任何内容。\n聊天后离开房间，AI朋友会简短记下它了解到的关于你的事。',
                      tw: '還沒有記住任何內容。\n聊天後離開聊天室，AI朋友會簡短記下它了解到關於你的事。')
              : [
                  if (chatMemory.key.isNotEmpty || chatMemory.events.isNotEmpty) tr('★ 항상 기억하는 것', '★ Always remembered', ja: '★ いつも覚えていること', zh: '★ 一直记住的事', tw: '★ 一直記住的事'),
                  for (final s in ChatMemory.slots)
                    if (chatMemory.key[s.$1] != null) '• ${s.$2}: ${chatMemory.key[s.$1]}',
                  for (final e in chatMemory.events) tr('• 큰 일: $e', '• Big event: $e', ja: '• 大きな出来事: $e', zh: '• 大事: $e', tw: '• 大事: $e', /*L10N*/ x: {'ar': '• حدث مهم: $e', 'de': '• Großes Ereignis: $e', 'el': '• Σημαντικό γεγονός: $e', 'es': '• Gran acontecimiento: $e', 'fa': '• رویداد مهم: $e', 'fil': '• Malaking pangyayari: $e', 'fr': '• Grand événement : $e', 'hi': '• बड़ी घटना: $e', 'hu': '• Fontos esemény: $e', 'id': '• Peristiwa besar: $e', 'it': '• Evento importante: $e', 'pl': '• Ważne wydarzenie: $e', 'pt': '• Grande acontecimento: $e', 'ru': '• Важное событие: $e', 'th': '• เหตุการณ์สำคัญ: $e', 'tr': '• Önemli olay: $e', 'vi': '• Sự kiện lớn: $e', 'kk': '• Маңызды оқиға: $e', 'km': '• ព្រឹត្តិការណ៍ធំ៖ $e', 'lo': '• ເຫດການສຳຄັນ: $e', 'mn': '• Том үйл явдал: $e', 'ms': '• Peristiwa besar: $e', 'my': '• အရေးကြီးဖြစ်ရပ်: $e', 'nl': '• Grote gebeurtenis: $e', 'uz': '• Muhim voqea: $e'} /*END*/),
                  if (chatMemory.facts.isNotEmpty) tr('\n그 밖에', '\nOther things', ja: '\nその他', zh: '\n其他', tw: '\n其他'),
                  for (final f in chatMemory.facts) '• $f',
                  '\n' + tr('기억 메모는 이 기기에 저장되고, 답을 만들 때 서버로 보내요. 대화 글은 품질 개선을 위해 계정과 분리해 최대 1년 보관할 수 있어요.', 'These notes are stored on this device and sent to the server when a reply is made. Chat text may be kept for up to a year, separated from your account, to improve quality.', ja: '記憶メモはこの端末に保存され、返信を作るときにサーバーへ送信されます。会話の文章は品質向上のため、アカウントと切り離して最長1年間保管されることがあります。', zh: '记忆笔记保存在本设备上，生成回复时会发送到服务器。为提升质量，聊天内容可能会与账号分离后保存最多一年。', tw: '記憶筆記儲存在這台裝置上，產生回覆時會傳送到伺服器。為了提升品質，聊天內容可能會與帳號分開保存，最長一年。', /*L10N*/ x: {'ar': 'تُحفظ هذه الملاحظات على هذا الجهاز وتُرسل إلى الخادم عند إنشاء الرد. قد يُحتفظ بنصوص المحادثة لمدة تصل إلى عام، منفصلةً عن حسابك، لتحسين الجودة.', 'de': 'Diese Notizen werden auf diesem Gerät gespeichert und beim Erstellen einer Antwort an den Server gesendet. Chattexte können zur Qualitätsverbesserung bis zu einem Jahr getrennt von deinem Konto aufbewahrt werden.', 'el': 'Αυτές οι σημειώσεις αποθηκεύονται σε αυτή τη συσκευή και αποστέλλονται στον διακομιστή όταν δημιουργείται μια απάντηση. Το κείμενο της συνομιλίας μπορεί να διατηρείται έως έναν χρόνο, χωριστά από τον λογαριασμό σας, για τη βελτίωση της ποιότητας.', 'es': 'Estas notas se guardan en este dispositivo y se envían al servidor al generar una respuesta. El texto del chat puede conservarse hasta un año, separado de tu cuenta, para mejorar la calidad.', 'fa': 'این یادداشت‌ها روی همین دستگاه ذخیره می‌شوند و هنگام ساختن پاسخ به سرور فرستاده می‌شوند. متن گفتگو ممکن است برای بهبود کیفیت، جدا از حساب شما، تا یک سال نگهداری شود.', 'fil': 'Naka-save ang mga talang ito sa device na ito at ipinapadala sa server kapag gumagawa ng sagot. Maaaring itago ang mga chat nang hanggang isang taon, hiwalay sa iyong account, para mapabuti ang kalidad.', 'fr': 'Ces notes sont enregistrées sur cet appareil et envoyées au serveur lors de la création d\'une réponse. Les textes des conversations peuvent être conservés jusqu\'à un an, séparés de votre compte, afin d\'améliorer la qualité.', 'hi': 'ये नोट्स इसी डिवाइस पर सेव होते हैं और जवाब बनाते समय सर्वर पर भेजे जाते हैं। गुणवत्ता सुधारने के लिए चैट का टेक्स्ट आपके खाते से अलग करके एक साल तक रखा जा सकता है।', 'hu': 'Ezeket a jegyzeteket ez az eszköz tárolja, és válasz készítésekor a szerverre kerülnek. A csevegések szövegét a minőség javítása érdekében a fiókodtól elkülönítve legfeljebb egy évig megőrizhetjük.', 'id': 'Catatan ini disimpan di perangkat ini dan dikirim ke server saat membuat balasan. Teks obrolan dapat disimpan hingga satu tahun, terpisah dari akunmu, untuk meningkatkan kualitas.', 'it': 'Queste note sono salvate su questo dispositivo e inviate al server quando viene creata una risposta. I testi delle chat possono essere conservati fino a un anno, separati dal tuo account, per migliorare la qualità.', 'pl': 'Te notatki są zapisywane na tym urządzeniu i wysyłane na serwer podczas tworzenia odpowiedzi. Treść czatów może być przechowywana do roku, oddzielnie od Twojego konta, w celu poprawy jakości.', 'pt': 'Estas anotações ficam salvas neste aparelho e são enviadas ao servidor quando uma resposta é criada. O texto das conversas pode ser guardado por até um ano, separado da sua conta, para melhorar a qualidade.', 'ru': 'Эти заметки хранятся на этом устройстве и отправляются на сервер при создании ответа. Тексты переписки могут храниться до года отдельно от вашего аккаунта для улучшения качества.', 'th': 'บันทึกความจำนี้เก็บไว้ในอุปกรณ์นี้ และจะส่งไปยังเซิร์ฟเวอร์เมื่อสร้างคำตอบ ข้อความแชตอาจถูกเก็บไว้ได้นานสูงสุด 1 ปี โดยแยกจากบัญชีของคุณ เพื่อปรับปรุงคุณภาพ', 'tr': 'Bu notlar bu cihazda saklanır ve yanıt oluşturulurken sunucuya gönderilir. Sohbet metinleri, kaliteyi iyileştirmek için hesabından ayrı olarak en fazla bir yıl saklanabilir.', 'vi': 'Các ghi chú này được lưu trên thiết bị này và gửi lên máy chủ khi tạo câu trả lời. Nội dung trò chuyện có thể được lưu tối đa một năm, tách khỏi tài khoản của bạn, để cải thiện chất lượng.', 'kk': 'Бұл жазбалар осы құрылғыда сақталады және жауап берілгенде серверге жіберіледі. Сапаны жақсарту үшін чат мәтіні аккаунтыңыздан бөлек бір жылға дейін сақталуы мүмкін.', 'km': 'កំណត់ចំណាំទាំងនេះរក្សាទុកក្នុងឧបករណ៍នេះ ហើយផ្ញើទៅម៉ាស៊ីនមេពេលបង្កើតចម្លើយ។ អត្ថបទជជែកអាចត្រូវរក្សាទុករហូតដល់មួយឆ្នាំ ដោយបំបែកពីគណនីរបស់អ្នក ដើម្បីកែលម្អគុណភាព។', 'lo': 'ບັນທຶກເຫຼົ່ານີ້ຖືກເກັບໄວ້ໃນອຸປະກອນນີ້ ແລະ ຈະສົ່ງໄປເຊີບເວີເມື່ອສ້າງຄຳຕອບ ຂໍ້ຄວາມແຊັດອາດຖືກເກັບໄວ້ສູງສຸດ 1 ປີ ໂດຍແຍກຈາກບັນຊີຂອງທ່ານ ເພື່ອປັບປຸງຄຸນນະພາບ', 'mn': 'Эдгээр тэмдэглэл энэ төхөөрөмжид хадгалагдах бөгөөд хариу үүсгэх үед серверт илгээгдэнэ. Чанарыг сайжруулах зорилгоор чатын бичвэрийг таны бүртгэлээс салгаж, нэг жил хүртэл хадгалж болно.', 'ms': 'Nota ini disimpan pada peranti ini dan dihantar ke pelayan apabila balasan dibuat. Teks sembang mungkin disimpan sehingga setahun, diasingkan daripada akaun anda, untuk meningkatkan kualiti.', 'my': 'ဒီမှတ်စုတွေကို ဒီစက်ထဲမှာ သိမ်းထားပြီး အကြောင်းပြန်တဲ့အခါ ဆာဗာသို့ ပို့ပါတယ်။ ဝန်ဆောင်မှုအရည်အသွေး တိုးတက်စေရန် သင့်အကောင့်နှင့် သီးခြားခွဲခြားထားသော ချတ်စာသားများကို တစ်နှစ်အထိ သိမ်းဆည်းထားနိုင်ပါသည်။', 'nl': 'Deze notities worden op dit apparaat opgeslagen en naar de server gestuurd wanneer er een antwoord wordt gemaakt. Chattekst kan tot een jaar worden bewaard, losgekoppeld van je account, om de kwaliteit te verbeteren.', 'uz': 'Bu qaydlar shu qurilmada saqlanadi va javob tayyorlanayotganda serverga yuboriladi. Suhbat matni sifatni yaxshilash uchun hisobingizdan ajratilgan holda bir yilgacha saqlanishi mumkin.'} /*END*/),
                ].join('\n')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('기억·대화 기록 지우기', 'Clear memory and chat history',
              ja: '記憶と会話履歴を消去',
              zh: '清除记忆和聊天记录',
              tw: '清除記憶和聊天紀錄'))),
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('닫기', 'Close', ja: '閉じる', zh: '关闭', tw: '關閉'))),
        ],
      ),
    );
    if (wipe != true) return;
    await chatMemory.clearAll();
    if (mounted) setState(() {});
  }

  Widget _menuRow(BuildContext context, IconData icon, String title, String sub, {VoidCallback? onTap}) {
    return Tappable(
      scale: 0.995,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.ink, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}


/// 계정 삭제 뒤의 마지막 화면. 메모리에 남은 상태가 다시 저장되지 않도록 앱을 닫게 한다.
class _DeletedScreen extends StatelessWidget {
  const _DeletedScreen();

  @override
  Widget build(BuildContext context) {
    final android = Theme.of(context).platform == TargetPlatform.android;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 54, color: AppColors.teal),
                const SizedBox(height: 18),
                Text(tr('계정이 삭제됐어요', 'Your account is deleted', ja: 'アカウントが削除されました', zh: '账号已删除', tw: '帳號已刪除'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Text(
                    android
                        ? tr('서버와 이 폰의 자료를 모두 지웠어요.\n다시 쓰려면 앱을 새로 열어 주세요.',
                            'Everything on the server and this phone has been erased.\nOpen the app again to start over.',
                                ja: 'サーバーとこのスマホのデータをすべて削除しました。\nまた使うには、アプリを開き直してください。',
                                zh: '已删除服务器和这部手机上的所有数据。\n如需再次使用，请重新打开应用。',
                                tw: '已刪除伺服器和這支手機上的所有資料。\n如需再次使用，請重新開啟 App。')
                        : tr('서버와 이 폰의 자료를 모두 지웠어요.\n앱을 완전히 닫았다가 다시 열면 처음부터 시작해요.',
                            'Everything on the server and this phone has been erased.\nClose the app completely and reopen it to start fresh.',
                                ja: 'サーバーとこのスマホのデータをすべて削除しました。\nアプリを完全に終了してから開き直すと、最初から始まります。',
                                zh: '已删除服务器和这部手机上的所有数据。\n完全关闭应用后重新打开，即可从头开始。',
                                tw: '已刪除伺服器和這支手機上的所有資料。\n完全關閉 App 後重新開啟，即可從頭開始。'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
                if (android) ...[
                  const SizedBox(height: 26),
                  GradientButton(label: tr('앱 닫기', 'Close app', ja: 'アプリを閉じる', zh: '关闭应用', tw: '關閉 App'), onTap: () => SystemNavigator.pop()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
