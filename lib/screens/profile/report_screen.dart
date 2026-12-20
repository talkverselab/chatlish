import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../services/points_service.dart';
import '../points/points_strings.dart';
import '../points/redo_screen.dart';
import '../../widgets/two_pane.dart';
import '../../widgets/ui_kit.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../data/nuance_data.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/pron_service.dart';
import '../../widgets/pron_thumbs.dart';
import '../../services/report_service.dart';
import '../../state/app_state.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../paywall/upgrade_sheet.dart';

/// 주간 학습 리포트 (기획 메모 09 Trigger 2 + 06 G·U·C 3축).
///
/// - 점수 요약: 학습/실전 점수 + 스트릭 + 레벨별 사용 분포 (닫힌 루프의 "점수" 표면)
/// - 3축 평가: 자연스러움 · 활용도 · 학습 가치 (메모 06)
/// - 약점 5가지: L1×타겟 페어별 함정 (메모 10-K) — 무료/Basic은 2개만 공개,
///   나머지 3개는 chatlish+ 잠금 = 메모 09의 전환 트리거 2 그대로.
/// - 문화 함의 카드: 표면 뜻 ≠ 진짜 의미 (메모 10-G)
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  /// 페어별 학습 함정 (메모 10-K) — 타겟 언어 기준 약점 5가지 시드.
  static Map<String, List<(String, String, int)>>
  get _weaknesses => <String, List<(String, String, int)>>{
    'en': [
      (
        tr(
          '관사 a/the',
          'Articles a/the',
          ja: '冠詞 a/the',
          zh: '冠词 a/the',
          tw: '冠詞 a/the',
        ),
        tr(
          '한국어에 없는 개념이라 거의 모든 문장에서 빠져요',
          'Often missing — a tough one if your language has no articles',
          ja: 'ほぼすべての文で抜けがちです — 冠詞のない言語の人には難しいポイント',
          zh: '几乎每句都会漏掉 — 母语没有冠词的人特别容易错',
          tw: '幾乎每句都會漏掉 — 母語沒有冠詞的人特別容易錯',
        ),
        82,
      ),
      (
        tr(
          '시제 조합',
          'Tense combinations',
          ja: '時制の組み合わせ',
          zh: '时态组合',
          tw: '時態組合',
        ),
        tr(
          'have been -ing 같은 완료+진행 결합을 피하는 패턴이 보여요',
          'You tend to avoid perfect + progressive forms like "have been -ing"',
          ja: '"have been -ing" のような完了進行形を避ける傾向があります',
          zh: '你倾向于避开 "have been -ing" 这类完成进行时',
          tw: '你傾向於避開 "have been -ing" 這類完成進行式',
        ),
        74,
      ),
      (
        tr(
          '전치사 in/on/at',
          'Prepositions in/on/at',
          ja: '前置詞 in/on/at',
          zh: '介词 in/on/at',
          tw: '介系詞 in/on/at',
        ),
        tr(
          '시간·장소 전치사를 서로 바꿔 쓰는 실수가 잦아요',
          'Time and place prepositions often get swapped',
          ja: '時間と場所の前置詞を取り違えることが多いです',
          zh: '时间和地点介词经常用混',
          tw: '時間和地點介系詞常常用混',
        ),
        68,
      ),
      (
        tr(
          '구동사 회피',
          'Avoiding phrasal verbs',
          ja: '句動詞を避けがち',
          zh: '回避短语动词',
          tw: '避開片語動詞',
        ),
        tr(
          'put up with 대신 딱딱한 단어(tolerate)만 골라요',
          'You pick stiff words (tolerate) instead of "put up with"',
          ja: '"put up with" の代わりに硬い単語(tolerate)を選びがちです',
          zh: '你总选生硬的词(tolerate),而不用 "put up with"',
          tw: '你總是選生硬的字(tolerate),而不用 "put up with"',
        ),
        61,
      ),
      (
        tr('어휘 레지스터', 'Register', ja: '言葉のレジスター', zh: '语域', tw: '語域'),
        tr(
          '격식/일상 어휘 구분이 흐려요 — 친구챗에 문어체가 섞여요',
          'Formal and casual words blur — bookish wording slips into friendly chats',
          ja: 'フォーマルとカジュアルの言葉が混ざり、友だちとのチャットに書き言葉が入ります',
          zh: '正式和口语词汇分不清 — 和朋友聊天时混进书面语',
          tw: '正式和口語詞彙分不清 — 跟朋友聊天時混進書面語',
        ),
        55,
      ),
    ],
    'ko': [
      (
        '은/는 vs 이/가',
        tr(
          '주제와 주어의 구분 — 모든 문장에 나오는 1순위 함정',
          'Topic vs subject — the number one trap, in every sentence',
          ja: '主題と主語の区別 — どの文にも出てくる一番の落とし穴',
          zh: '话题与主语的区分 — 每句都会遇到的头号陷阱',
          tw: '主題與主詞的區分 — 每句都會遇到的頭號陷阱',
        ),
        85,
      ),
      (
        tr(
          '어순 SOV',
          'SOV word order',
          ja: 'SOV の語順',
          zh: 'SOV 语序',
          tw: 'SOV 語序',
        ),
        tr(
          '동사를 문장 끝에 두는 습관이 아직 안 잡혔어요',
          'Putting the verb at the end is not a habit yet',
          ja: '動詞を文末に置く習慣がまだ身についていません',
          zh: '还没养成把动词放在句末的习惯',
          tw: '還沒養成把動詞放在句尾的習慣',
        ),
        76,
      ),
      (
        tr('경어 단계', 'Speech levels', ja: '敬語のレベル', zh: '敬语等级', tw: '敬語等級'),
        tr(
          '해요체와 합쇼체가 한 대화 안에서 섞여요',
          '해요 and 합쇼 styles get mixed in one conversation',
          ja: '一つの会話の中で 해요体と 합쇼体が混ざります',
          zh: '同一段对话里 해요体和 합쇼体混着用',
          tw: '同一段對話裡 해요體和 합쇼體混著用',
        ),
        70,
      ),
      (
        tr('받침 발음', 'Final consonants', ja: 'パッチムの発音', zh: '收音发音', tw: '收尾音發音'),
        tr(
          'ㄱ/ㅂ/ㄷ 받침과 연음 규칙이 약해요',
          'ㄱ/ㅂ/ㄷ endings and linking sounds are weak',
          ja: 'ㄱ/ㅂ/ㄷ パッチムと連音のルールが弱いです',
          zh: 'ㄱ/ㅂ/ㄷ 收音和连音规则较弱',
          tw: 'ㄱ/ㅂ/ㄷ 收尾音和連音規則較弱',
        ),
        62,
      ),
      (
        tr(
          '한자어/고유어',
          'Sino-Korean vs native words',
          ja: '漢字語と固有語',
          zh: '汉字词与固有词',
          tw: '漢字詞與固有詞',
        ),
        tr(
          '격식 맥락에서 고유어를, 일상에서 한자어를 골라요',
          'Native words in formal settings, Sino-Korean words in casual ones',
          ja: 'フォーマルな場面で固有語を、日常で漢字語を選んでいます',
          zh: '正式场合用固有词,日常却用汉字词',
          tw: '正式場合用固有詞,日常卻用漢字詞',
        ),
        54,
      ),
    ],
    'ja': [
      (
        tr('조사 は/が', 'Particles は/が', ja: '助詞 は/が', zh: '助词 は/が', tw: '助詞 は/が'),
        tr(
          '주제·주어 구분이 은/는 vs 이/가와 같은 급의 함정이에요',
          'Topic vs subject — one of the biggest traps',
          ja: '主題と主語の区別 — 最大の落とし穴の一つです',
          zh: '话题与主语的区分 — 最大的陷阱之一',
          tw: '主題與主詞的區分 — 最大的陷阱之一',
        ),
        80,
      ),
      (
        tr(
          '경어(겸양/존경)',
          'Keigo (humble/respectful)',
          ja: '敬語(謙譲/尊敬)',
          zh: '敬语(自谦/尊敬)',
          tw: '敬語(謙讓/尊敬)',
        ),
        tr(
          '謙譲語와 尊敬語의 방향이 자주 뒤집혀요',
          '謙譲語 and 尊敬語 often point the wrong way',
          ja: '謙譲語と尊敬語の向きがよく逆になります',
          zh: '謙譲語和尊敬語的方向经常用反',
          tw: '謙譲語和尊敬語的方向常常用反',
        ),
        73,
      ),
      (
        tr(
          '한자 음독/훈독',
          'Kanji readings',
          ja: '漢字の音読み・訓読み',
          zh: '汉字音读/训读',
          tw: '漢字音讀/訓讀',
        ),
        tr(
          '음독·훈독 선택이 불안정해요',
          'Choosing between on and kun readings is shaky',
          ja: '音読みと訓読みの選び方が不安定です',
          zh: '音读和训读的选择不稳定',
          tw: '音讀和訓讀的選擇不穩定',
        ),
        67,
      ),
      (
        tr('수수표현', 'Giving and receiving', ja: '授受表現', zh: '授受表达', tw: '授受表達'),
        tr(
          'あげる/くれる/もらう의 방향 감각이 약해요',
          'The direction of あげる/くれる/もらう is unclear',
          ja: 'あげる/くれる/もらう の方向がつかめていません',
          zh: 'あげる/くれる/もらう 的方向感较弱',
          tw: 'あげる/くれる/もらう 的方向感較弱',
        ),
        60,
      ),
      (
        'ている',
        tr(
          '~고 있다와 1:1이 아닌 상태 용법을 놓쳐요',
          'You miss the state meaning that is not simply "be -ing"',
          ja: '単なる進行ではない「状態」の用法を見落としています',
          zh: '忽略了不只是“正在”的状态用法',
          tw: '忽略了不只是「正在」的狀態用法',
        ),
        53,
      ),
    ],
    'zh': [
      (
        tr('성조', 'Tones', ja: '声調', zh: '声调', tw: '聲調'),
        tr(
          '2성과 3성의 구분이 특히 약해요',
          'Telling tone 2 from tone 3 is the weak spot',
          ja: '第2声と第3声の区別が特に弱いです',
          zh: '二声和三声特别难分',
          tw: '二聲和三聲特別難分',
        ),
        84,
      ),
      (
        tr('어순 전환', 'Word order', ja: '語順', zh: '语序', tw: '語序'),
        tr(
          'SOV 습관이 남아 목적어가 동사 뒤로 늦게 와요',
          'Word order from your own language slips in',
          ja: '母語の語順が混ざってしまいます',
          zh: '母语的语序会不自觉地带进来',
          tw: '母語的語序會不自覺地帶進來',
        ),
        72,
      ),
      (
        tr('분류사', 'Measure words', ja: '量詞', zh: '量词', tw: '量詞'),
        tr(
          '个에 몰아 쓰는 패턴 — 张/条/件 구분이 필요해요',
          'Leaning on 个 — 张/条/件 need sorting out',
          ja: '个 に頼りがち — 张/条/件 の使い分けが必要です',
          zh: '总用个 — 张/条/件 需要分清',
          tw: '總是用 个 — 张/条/件 需要分清',
        ),
        66,
      ),
      (
        tr('了의 용법', 'Uses of 了', ja: '了 の用法', zh: '了的用法', tw: '了的用法'),
        tr(
          '완료와 변화의 了를 혼용해요',
          'Completion 了 and change 了 get mixed up',
          ja: '完了の了と変化の了を混同しています',
          zh: '完成的了和变化的了混着用',
          tw: '完成的了和變化的了混著用',
        ),
        59,
      ),
      (
        tr('한자어 간극', 'False friends', ja: '紛らわしい語', zh: '形似义异词', tw: '形似義異詞'),
        tr(
          '같은 한자인데 한국어와 뜻이 다른 단어에서 실수해요',
          'Words that look familiar from your language but mean something else',
          ja: '母語で見覚えがあるのに意味が違う語でミスします',
          zh: '看着像母语里的词,意思却不一样,容易出错',
          tw: '看起來像母語裡的詞,意思卻不一樣,容易出錯',
        ),
        52,
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final target = appState.targetLang;
    final weak = _weaknesses[target] ?? _weaknesses['en']!;
    final nuances = NuanceData.forLang(target == 'tw' ? 'zh' : target);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(
          tr('학습 리포트', 'Learning report', ja: '学習レポート', zh: '学习报告', tw: '學習報告'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AnimatedBuilder(
        animation: Listenable.merge([progress, reportService, pron]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            _sectionHeader(
              tr(
                '대화 리포트',
                'Conversation report',
                ja: '会話レポート',
                zh: '对话报告',
                tw: '對話報告',
              ),
            ),
            ConversationReportSection(lang: target),
            if (pron.forLang(target).isNotEmpty) ...[
              const SizedBox(height: 24),
              _sectionHeader(
                tr(
                  '발음 연습',
                  'Pronunciation practice',
                  ja: '発音練習',
                  zh: '发音练习',
                  tw: '發音練習',
                ),
              ),
              _pronCard(context, target),
            ],
            const SizedBox(height: 24),
            _scoreHero(context),
            const SizedBox(height: 24),
            if (reportService.saved(target)?.hasAxes != true) ...[
              _sectionHeader(
                tr(
                  '3축 평가 (예시)',
                  '3-axis rating (sample)',
                  ja: '3軸評価(例)',
                  zh: '三维评分(示例)',
                  tw: '三維評分(範例)',
                ),
              ),
              _gucCard(context),
              const SizedBox(height: 24),
            ],
            _sectionHeader(
              tr(
                '표현 축 커버리지',
                'Expression coverage',
                ja: '表現カバレッジ',
                zh: '表达覆盖',
                tw: '表達涵蓋',
              ),
            ),
            Text(
              tr(
                '사다리에서 실제로 올라본 델타 축 — 실사용 기록으로 채워져요',
                'Kinds of expression you have tried on the expression ladder — filled in from real use',
                ja: '表現ラダーで試した表現の種類 — 実際の使用から記録されます',
                zh: '你在表达阶梯上试过的表达类型 — 根据实际使用记录',
                tw: '你在表達階梯上試過的表達類型 — 根據實際使用記錄',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            _deltaCoverage(context),
            const SizedBox(height: 24),
            if (reportService.saved(target) == null) ...[
              _sectionHeader(
                tr(
                  '자주 나오는 약점 (예시)',
                  'Common weak points (sample)',
                  ja: 'よくある弱点(例)',
                  zh: '常见弱点(示例)',
                  tw: '常見弱點(範例)',
                ),
              ),
              Text(
                tr(
                  '${Language.byCode(target).native} 학습자에게 흔한 함정이에요 — 위에서 리포트를 만들면 내 대화에서 찾은 약점으로 바뀌어요',
                  'Common traps for ${Language.byCode(target).native} learners — make a report above to see weak points from your own chats',
                  ja: '${Language.byCode(target).native} 学習者によくある落とし穴です — 上でレポートを作ると、自分の会話から見つけた弱点に変わります',
                  zh: '这是${Language.byCode(target).native}学习者常见的陷阱 — 在上方生成报告后,会换成从你的对话中找到的弱点',
                  tw: '這是${Language.byCode(target).native}學習者常見的陷阱 — 在上方產生報告後,會換成從你的對話中找到的弱點',
                  /*L10N*/ x: {
                    'ar':
                        'فخاخ شائعة لمتعلمي ${Language.byCode(target).native} — أنشئ تقريرًا في الأعلى لترى نقاط الضعف من محادثاتك أنت',
                    'de':
                        'Typische Fallen beim ${Language.byCode(target).native}-Lernen — erstelle oben einen Bericht, um Schwächen aus deinen eigenen Chats zu sehen',
                    'el':
                        'Συνηθισμένες παγίδες για όσους μαθαίνουν ${Language.byCode(target).native} — φτιάξε αναφορά πιο πάνω για να δεις αδύναμα σημεία από τις δικές σου συνομιλίες',
                    'es':
                        'Trampas comunes al aprender ${Language.byCode(target).native} — crea un informe arriba para ver los puntos débiles de tus propios chats',
                    'fa':
                        'دام‌های رایج زبان‌آموزان ${Language.byCode(target).native} — برای دیدن نقاط ضعف گفت‌وگوهای خودتان، بالا یک گزارش بسازید',
                    'fil':
                        'Mga karaniwang patibong para sa mga nag-aaral ng ${Language.byCode(target).native} — gumawa ng report sa itaas para makita ang mga kahinaan mula sa sarili mong mga chat',
                    'fr':
                        'Pièges fréquents pour qui apprend ${Language.byCode(target).native} — crée un rapport ci-dessus pour voir les points faibles de tes propres discussions',
                    'hi':
                        '${Language.byCode(target).native} सीखने वालों के आम जाल — अपनी चैट की कमज़ोरियाँ देखने के लिए ऊपर रिपोर्ट बनाएँ',
                    'hu':
                        'Gyakori csapdák ennél a nyelvnél: ${Language.byCode(target).native} — készíts fent jelentést, hogy a saját beszélgetéseid gyenge pontjait lásd',
                    'id':
                        'Jebakan umum bagi pelajar ${Language.byCode(target).native} — buat laporan di atas untuk melihat kelemahan dari obrolanmu sendiri',
                    'it':
                        'Trappole comuni per chi studia ${Language.byCode(target).native} — crea un report qui sopra per vedere i punti deboli delle tue chat',
                    'pl':
                        'Częste pułapki uczących się języka: ${Language.byCode(target).native} — zrób raport powyżej, aby zobaczyć słabe punkty z własnych rozmów',
                    'pt':
                        'Armadilhas comuns para quem aprende ${Language.byCode(target).native} — crie um relatório acima para ver os pontos fracos das suas próprias conversas',
                    'ru':
                        'Типичные ловушки для изучающих язык: ${Language.byCode(target).native} — сделай отчёт выше, чтобы увидеть слабые места из своих чатов',
                    'th':
                        'กับดักที่ผู้เรียน${Language.byCode(target).native}เจอบ่อย — สร้างรายงานด้านบนเพื่อดูจุดอ่อนจากแชตของคุณเอง',
                    'tr':
                        '${Language.byCode(target).native} öğrenenlerin sık düştüğü tuzaklar — kendi sohbetlerindeki zayıf noktaları görmek için yukarıdan rapor oluştur',
                    'vi':
                        'Những cái bẫy thường gặp với người học ${Language.byCode(target).native} — tạo báo cáo ở trên để xem điểm yếu từ chính cuộc trò chuyện của bạn',
                        'kk': 'Үйренушілерге тән тұзақтар (${Language.byCode(target).native}) — өз чаттарыңыздағы әлсіз тұстарды көру үшін жоғарыда есеп жасаңыз',
                        'km': 'អន្ទាក់ទូទៅសម្រាប់អ្នករៀន ${Language.byCode(target).native} — បង្កើតរបាយការណ៍ខាងលើ ដើម្បីមើលចំណុចខ្សោយពីការជជែករបស់អ្នកផ្ទាល់',
                        'lo': 'ກັບດັກທີ່ຜູ້ຮຽນ ${Language.byCode(target).native} ພົບເລື້ອຍ — ສ້າງລາຍງານຢູ່ຂ້າງເທິງ ເພື່ອເບິ່ງຈຸດອ່ອນຈາກແຊັດຂອງທ່ານເອງ',
                        'mn': '${Language.byCode(target).native} хэл суралцагчдын түгээмэл урхи — өөрийн чатаас илэрсэн сул талыг харахын тулд дээрээс тайлан үүсгээрэй',
                        'ms': 'Perangkap lazim bagi pelajar ${Language.byCode(target).native} — buat laporan di atas untuk melihat kelemahan daripada sembang anda sendiri',
                        'my': '${Language.byCode(target).native} သင်ယူသူတွေ ကြုံလေ့ရှိတဲ့ ထောင်ချောက်များ — သင့်ချတ်ထဲက အားနည်းချက်တွေ ကြည့်ဖို့ အပေါ်မှာ အစီရင်ခံစာ ပြုလုပ်ပါ',
                        'nl': 'Bekende valkuilen voor wie ${Language.byCode(target).native} leert — maak hierboven een rapport om de zwakke punten uit je eigen chats te zien',
                        'uz': '${Language.byCode(target).native} oʻrganuvchilar uchun odatiy tuzoqlar — oʻz suhbatlaringizdagi zaif joylarni koʻrish uchun yuqorida hisobot yarating',
                  } /*END*/,
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < weak.length; i++)
                _weaknessCard(context, i, weak[i]),
              const SizedBox(height: 24),
            ],
            if (nuances.isNotEmpty) ...[
              _sectionHeader(
                tr(
                  '진짜 의미 카드',
                  'Real meaning cards',
                  ja: '本当の意味カード',
                  zh: '真正含义卡',
                  tw: '真正含義卡',
                ),
              ),
              Text(
                tr(
                  '표면 뜻과 진짜 의미가 다른 표현 — 이번 주 복습 추천',
                  'Expressions that mean more than they say — suggested review this week',
                  ja: '表面の意味と本当の意味が違う表現 — 今週の復習におすすめ',
                  zh: '字面意思和真正含义不同的表达 — 本周推荐复习',
                  tw: '字面意思和真正含義不同的表達 — 本週推薦複習',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              for (final n in nuances.take(3)) _nuanceCard(n),
            ],
          ],
        ),
      ),
    );
  }

  /// 발음 점수가 낮았던 문장 중 학습자가 "이걸 말하려 했다"고 고른 것 — 듣고 따라 말한다.
  Widget _pronCard(BuildContext context, String lang) {
    final list = pron.forLang(lang).take(8).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              '발음이 잘 안 들렸던 문장이에요. ▶ 로 듣고 따라 말해 보세요.',
              'These were hard to make out. Tap ▶ to listen, then say it again.',
              ja: '聞き取りにくかった文です。▶ で聞いて、もう一度言ってみましょう。',
              zh: '这些句子不太好听清。点 ▶ 听一听,再说一遍。',
              tw: '這些句子不太好聽清楚。點 ▶ 聽一聽,再說一遍。',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          for (final it in list)
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          it.text,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                        if (it.heard.isNotEmpty && it.heard != it.text)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              it.score == 0
                                  ? tr(
                                      '내가 한 말: ${it.heard}',
                                      'You said: ${it.heard}',
                                      ja: '言ったこと: ${it.heard}',
                                      zh: '你说的:${it.heard}',
                                      tw: '你說的:${it.heard}',
                                      /*L10N*/ x: {
                                        'ar': 'قلتَ: ${it.heard}',
                                        'de': 'Du hast gesagt: ${it.heard}',
                                        'el': 'Είπες: ${it.heard}',
                                        'es': 'Dijiste: ${it.heard}',
                                        'fa': 'شما گفتید: ${it.heard}',
                                        'fil': 'Sinabi mo: ${it.heard}',
                                        'fr': 'Tu as dit : ${it.heard}',
                                        'hi': 'आपने कहा: ${it.heard}',
                                        'hu': 'Ezt mondtad: ${it.heard}',
                                        'id': 'Kamu bilang: ${it.heard}',
                                        'it': 'Hai detto: ${it.heard}',
                                        'pl': 'Twoje słowa: ${it.heard}',
                                        'pt': 'Você disse: ${it.heard}',
                                        'ru': 'Твои слова: ${it.heard}',
                                        'th': 'คุณพูดว่า: ${it.heard}',
                                        'tr': 'Söylediğin: ${it.heard}',
                                        'vi': 'Bạn đã nói: ${it.heard}',
                                        'kk': 'Сіз айттыңыз: ${it.heard}',
                                        'km': 'អ្នកបាននិយាយ៖ ${it.heard}',
                                        'lo': 'ທ່ານເວົ້າວ່າ: ${it.heard}',
                                        'mn': 'Таны хэлсэн: ${it.heard}',
                                        'ms': 'Anda sebut: ${it.heard}',
                                        'my': 'သင်ပြောခဲ့တာ: ${it.heard}',
                                        'nl': 'Jij zei: ${it.heard}',
                                        'uz': 'Siz aytdingiz: ${it.heard}',
                                      } /*END*/,
                                    )
                                  : tr(
                                      '들린 말: ${it.heard} · ${pronLabel(it.score)}',
                                      'Heard: ${it.heard} · ${pronLabel(it.score)}',
                                      ja: '聞こえた言葉: ${it.heard} · ${pronLabel(it.score)}',
                                      zh: '听到的:${it.heard} · ${pronLabel(it.score)}',
                                      tw: '聽到的:${it.heard} · ${pronLabel(it.score)}',
                                      /*L10N*/ x: {
                                        'ar':
                                            'ما سُمع: ${it.heard} · ${pronLabel(it.score)}',
                                        'de':
                                            'Gehört: ${it.heard} · ${pronLabel(it.score)}',
                                        'el':
                                            'Ακούστηκε: ${it.heard} · ${pronLabel(it.score)}',
                                        'es':
                                            'Se oyó: ${it.heard} · ${pronLabel(it.score)}',
                                        'fa':
                                            'شنیده شد: ${it.heard} · ${pronLabel(it.score)}',
                                        'fil':
                                            'Narinig: ${it.heard} · ${pronLabel(it.score)}',
                                        'fr':
                                            'Entendu : ${it.heard} · ${pronLabel(it.score)}',
                                        'hi':
                                            'सुनाई दिया: ${it.heard} · ${pronLabel(it.score)}',
                                        'hu':
                                            'Ezt hallottuk: ${it.heard} · ${pronLabel(it.score)}',
                                        'id':
                                            'Terdengar: ${it.heard} · ${pronLabel(it.score)}',
                                        'it':
                                            'Sentito: ${it.heard} · ${pronLabel(it.score)}',
                                        'pl':
                                            'Usłyszano: ${it.heard} · ${pronLabel(it.score)}',
                                        'pt':
                                            'Ouvido: ${it.heard} · ${pronLabel(it.score)}',
                                        'ru':
                                            'Услышано: ${it.heard} · ${pronLabel(it.score)}',
                                        'th':
                                            'ที่ได้ยิน: ${it.heard} · ${pronLabel(it.score)}',
                                        'tr':
                                            'Duyulan: ${it.heard} · ${pronLabel(it.score)}',
                                        'vi':
                                            'Nghe được: ${it.heard} · ${pronLabel(it.score)}',
                                            'kk': 'Естілгені: ${it.heard} · ${pronLabel(it.score)}',
                                            'km': 'បានឮ៖ ${it.heard} · ${pronLabel(it.score)}',
                                            'lo': 'ທີ່ໄດ້ຍິນ: ${it.heard} · ${pronLabel(it.score)}',
                                            'mn': 'Сонсогдсон: ${it.heard} · ${pronLabel(it.score)}',
                                            'ms': 'Didengar: ${it.heard} · ${pronLabel(it.score)}',
                                            'my': 'ကြားရတာ: ${it.heard} · ${pronLabel(it.score)}',
                                            'nl': 'Gehoord: ${it.heard} · ${pronLabel(it.score)}',
                                            'uz': 'Eshitildi: ${it.heard} · ${pronLabel(it.score)}',
                                      } /*END*/,
                                    ),
                              style: AppType.micro,
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              pronLabel(it.score),
                              style: AppType.micro,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('듣기', 'Listen', ja: '聞く', zh: '播放', tw: '播放'),
                  icon: const Icon(
                    Icons.play_circle_fill_rounded,
                    color: AppColors.teal,
                    size: 30,
                  ),
                  onPressed: () async {
                    final ok = await pron.speak(it.text, it.lang);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          content: Text(
                            tr(
                              '이 언어의 음성이 폰에 없어요 — 폰 설정의 음성 출력에서 받을 수 있어요',
                              "Your phone has no voice for this language — download one in your phone's text-to-speech settings",
                              ja: 'この言語の音声がスマホにありません — スマホの読み上げ(音声出力)設定からダウンロードできます',
                              zh: '手机上没有这种语言的语音 — 可以在手机的文字转语音设置中下载',
                              tw: '手機上沒有這個語言的語音 — 可以在手機的文字轉語音設定中下載',
                            ),
                          ),
                        ),
                      );
                    }
                  },
                ),
                IconButton(
                  tooltip: tr('지우기', 'Remove', ja: '削除', zh: '删除', tw: '刪除'),
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.inkFaint,
                    size: 18,
                  ),
                  onPressed: () => pron.remove(it),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t.toUpperCase(), style: AppType.eyebrow),
  );

  // ---- 점수 요약 -----------------------------------------------------------

  Widget _scoreHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.cityDusk,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _heroStat(
                tr(
                  '학습 점수',
                  'Learning score',
                  ja: '学習スコア',
                  zh: '学习分数',
                  tw: '學習分數',
                ),
                '${progress.learnPoints}',
              ),
              _heroDivider(),
              _heroStat(
                tr(
                  '실전 점수',
                  'Real-use score',
                  ja: '実戦スコア',
                  zh: '实战分数',
                  tw: '實戰分數',
                ),
                '${progress.usePoints}',
              ),
              _heroDivider(),
              _heroStat(
                tr('연속 학습', 'Streak', ja: '連続学習', zh: '连续学习', tw: '連續學習'),
                tr(
                  '${progress.streakDays}일',
                  progress.streakDays == 1
                      ? '1 day'
                      : '${progress.streakDays} days',
                  ja: '${progress.streakDays}日',
                  zh: '${progress.streakDays}天',
                  tw: '${progress.streakDays}天',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            tr(
              '레벨별 사다리 사용',
              'Ladder use by level',
              ja: 'レベル別のラダー使用',
              zh: '各级别阶梯使用',
              tw: '各級別階梯使用',
            ),
            style: AppType.micro.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 8),
          _levelBars(),
        ],
      ),
    );
  }

  Widget _heroStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppType.serif(22, color: Colors.white)),
          const SizedBox(height: 2),
          Text(label, style: AppType.micro.copyWith(color: Colors.white60)),
        ],
      ),
    );
  }

  Widget _heroDivider() =>
      Container(width: 1, height: 34, color: Colors.white12);

  Widget _levelBars() {
    const levels = ['A1', 'A2', 'B1', 'B2'];
    final max = progress.usedByLevel.values.fold<int>(
      1,
      (m, v) => v > m ? v : m,
    );
    return Row(
      children: [
        for (final l in levels) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: ((progress.usedByLevel[l] ?? 0) / max).clamp(
                      0.04,
                      1.0,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.learnGradient,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$l · ${progress.usedByLevel[l] ?? 0}',
                  style: AppType.micro.copyWith(
                    color: Colors.white54,
                    fontSize: 9.5,
                  ),
                ),
              ],
            ),
          ),
          if (l != levels.last) const SizedBox(width: 8),
        ],
      ],
    );
  }

  // ---- G·U·C 3축 -----------------------------------------------------------

  Widget _gucCard(BuildContext context) {
    // 프로토타입 산식: 시드 + 실전 점수의 미세 반영 (실측은 라벨링 서버 연결 후).
    final boost = (progress.usePoints ~/ 40).clamp(0, 12);
    final axes = <(String, String, int, Color)>[
      (
        tr('자연스러움', 'Naturalness', ja: '自然さ', zh: '自然度', tw: '自然度'),
        tr(
          'Naturalness — 원어민이 실제 쓰는 표현인가',
          'Do native speakers really say it this way?',
          ja: 'ネイティブが実際にこう言う?',
          zh: '母语者真的会这么说吗?',
          tw: '母語人士真的會這樣說嗎?',
        ),
        58 + boost,
        AppColors.teal,
      ),
      (
        tr('활용도', 'Usefulness', ja: '活用度', zh: '实用度', tw: '實用度'),
        tr(
          'Utility — 자주, 여러 맥락에서 쓸 수 있는가',
          'Can you use it often, in many situations?',
          ja: 'いろいろな場面でよく使える?',
          zh: '能在很多场合经常用吗?',
          tw: '能在很多場合常常用嗎?',
        ),
        71 + boost ~/ 2,
        AppColors.indigo,
      ),
      (
        tr('학습 가치', 'Learning value', ja: '学習価値', zh: '学习价值', tw: '學習價值'),
        tr(
          'Learning value — 다음 단계로 이어지는가',
          'Does it lead you to the next level?',
          ja: '次のレベルにつながる?',
          zh: '能帮你迈向下一级吗?',
          tw: '能幫你邁向下一級嗎?',
        ),
        64 + boost,
        AppColors.coral,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          for (final (label, sub, score, color) in axes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$score',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: score / 100,
                      minHeight: 5,
                      backgroundColor: AppColors.surfaceAlt,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---- 표현 축 커버리지 (delta enum 10축 × 실사용 카운트) --------------------

  /// 사다리 발화에 붙은 delta 태그의 누적 사용 — "약점"의 실데이터 축.
  /// 아직 0회인 축이 다음 학습 목표가 된다 (라벨링 서버 연결 전의 정직한 신호).
  Widget _deltaCoverage(BuildContext context) {
    final unused = deltaLabelKo.keys
        .where((k) => (progress.deltaUsed[k] ?? 0) == 0)
        .toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in deltaLabelKo.entries)
                _deltaChip(deltaLabel(e.key), progress.deltaUsed[e.key] ?? 0),
            ],
          ),
          if (unused.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.flag_outlined,
                  size: 14,
                  color: AppColors.coral,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tr(
                      '다음 목표: ${unused.take(3).map(deltaLabel).join(' · ')} 축의 표현을 사다리에서 올라보세요',
                      'Next goal: try ${unused.take(3).map(deltaLabel).join(' · ')} expressions on the ladder',
                      ja: '次の目標: ラダーで ${unused.take(3).map(deltaLabel).join(' · ')} の表現を試してみましょう',
                      zh: '下一个目标:在阶梯上试试 ${unused.take(3).map(deltaLabel).join(' · ')} 类表达',
                      tw: '下一個目標:在階梯上試試 ${unused.take(3).map(deltaLabel).join(' · ')} 類表達',
                    ),
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.coralDeep,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _deltaChip(String label, int count) {
    final used = count > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: used ? AppColors.tealSoft : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: used
            ? Border.all(color: AppColors.teal.withValues(alpha: 0.4))
            : null,
      ),
      child: Text(
        used ? '$label ×$count' : label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: used ? AppColors.tealDeep : AppColors.inkFaint,
        ),
      ),
    );
  }

  // ---- 약점 카드 (2 공개 + 3 잠금 = Trigger 2) ------------------------------

  Widget _weaknessCard(
    BuildContext context,
    int index,
    (String, String, int) w,
  ) {
    final locked = index >= 2 && !progress.tier.atLeast(Tier.pro);
    final (title, detail, severity) = w;
    return GestureDetector(
      onTap: locked
          ? () => showUpgradeSheet(
              context,
              trigger: tr(
                '약점 3가지가 더 발견됐어요 — chatlish+에서 전체 분석과 보강 경로를 확인하세요',
                'We found 3 more weak points — see the full analysis and how to fix them with chatlish+',
                ja: '弱点があと3つ見つかりました — chatlish+ で詳しい分析と克服方法を確認しましょう',
                zh: '又发现了 3 个弱点 — 用 chatlish+ 查看完整分析和改进方法',
                tw: '又發現了 3 個弱點 — 用 chatlish+ 查看完整分析和改善方法',
              ),
            )
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: locked
                    ? AppColors.surfaceAlt
                    : (severity >= 75
                              ? AppColors.danger
                              : severity >= 60
                              ? AppColors.warn
                              : AppColors.teal)
                          .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: locked
                  ? const Icon(
                      Icons.lock_rounded,
                      size: 16,
                      color: AppColors.inkFaint,
                    )
                  : Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: severity >= 75
                            ? AppColors.danger
                            : severity >= 60
                            ? AppColors.warn
                            : AppColors.teal,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: locked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 130,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          tr(
                            'chatlish+에서 확인',
                            'See with chatlish+',
                            ja: 'chatlish+ で確認',
                            zh: '用 chatlish+ 查看',
                            tw: '用 chatlish+ 查看',
                          ),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.purple,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                            Text(
                              tr(
                                '빈도 $severity%',
                                'Frequency $severity%',
                                ja: '頻度 $severity%',
                                zh: '频率 $severity%',
                                tw: '頻率 $severity%',
                                /*L10N*/ x: {
                                  'ar': 'التكرار $severity%',
                                  'de': 'Häufigkeit $severity %',
                                  'el': 'Συχνότητα $severity%',
                                  'es': 'Frecuencia $severity%',
                                  'fa': 'بسامد $severity%',
                                  'fil': 'Dalas $severity%',
                                  'fr': 'Fréquence $severity %',
                                  'hi': 'फ़्रीक्वेंसी $severity%',
                                  'hu': 'Gyakoriság: $severity%',
                                  'id': 'Frekuensi $severity%',
                                  'it': 'Frequenza $severity%',
                                  'pl': 'Częstość $severity%',
                                  'pt': 'Frequência $severity%',
                                  'ru': 'Частота $severity%',
                                  'th': 'ความถี่ $severity%',
                                  'tr': 'Sıklık %$severity',
                                  'vi': 'Tần suất $severity%',
                                  'kk': 'Жиілігі $severity%',
                                  'km': 'ភាពញឹកញាប់ $severity%',
                                  'lo': 'ຄວາມຖີ່ $severity%',
                                  'mn': 'Давтамж $severity%',
                                  'ms': 'Kekerapan $severity%',
                                  'my': 'ကြိမ်နှုန်း $severity%',
                                  'nl': 'Frequentie $severity%',
                                  'uz': 'Uchrash chastotasi: $severity%',
                                } /*END*/,
                              ),
                              style: AppType.micro,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
            ),
            if (locked)
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkFaint,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }

  // ---- 문화 함의 카드 -------------------------------------------------------

  Widget _nuanceCard(NuanceEntry n) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '"${n.phrase}"',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: n.riskColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  n.riskLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: n.riskColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _nuanceLine(
            tr('사전 뜻', 'Literal', ja: '辞書の意味', zh: '字面意思', tw: '字面意思'),
            n.literal,
            AppColors.inkFaint,
          ),
          const SizedBox(height: 4),
          _nuanceLine(
            tr('진짜 의미', 'Implied', ja: '本当の意味', zh: '真正含义', tw: '真正含義'),
            n.implied,
            AppColors.tealDeep,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.tips_and_updates_outlined,
                size: 13,
                color: n.riskColor,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  n.tip,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: n.riskColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nuanceLine(String label, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 56, child: Text(label, style: AppType.micro)),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// 내 대화에서 뽑은 실제 리포트(2026-11-26): 만들기 버튼 → 서버 분석(1~3분) → 요약·점수·교정·약점·잘한 점·다음 연습.
/// 약점은 2개까지 공개, 나머지는 chatlish+(메모 09 Trigger 2 그대로). 교정은 전부 공개.
class ConversationReportSection extends StatefulWidget {
  const ConversationReportSection({super.key, required this.lang});
  final String lang;

  @override
  State<ConversationReportSection> createState() =>
      _ConversationReportSectionState();
}

class _ConversationReportSectionState extends State<ConversationReportSection> {
  int _sel = 0; // 보고 있는 리포트(0 = 가장 최근)
  final _shotKey = GlobalKey();
  bool _exporting = false;

  /// 화면에 그려진 리포트를 그대로 PDF 한 장에 담아 공유(글꼴이 다른 언어도 화면 그대로 나온다).
  Future<void> _exportPdf(ConversationReport r) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final box =
          _shotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (box == null) return;
      final img = await box.toImage(pixelRatio: 2.5);
      final png = (await img.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      const w = 595.0; // A4 너비(pt). 높이는 리포트 길이에 맞춘다
      final h = w * img.height / img.width;
      final doc = pw.Document(title: 'Chatlish report');
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(w, h + 48, marginAll: 24),
          build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
        ),
      );
      final d = r.at;
      final name =
          'chatlish_report_${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}.pdf';
      await Printing.sharePdf(bytes: await doc.save(), filename: name);
    } catch (_) {
      // 공유 창을 닫았거나 그리지 못한 경우 — 조용히
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// 다른 메신저의 대화 캡처를 골라 리포트를 만든다(무료 1장, chatlish+ 3장까지).
  Future<void> _fromShots() async {
    if (reportService.running) return;
    if (reportService.needsUpgrade(widget.lang)) {
      showUpgradeSheet(context,
          trigger: tr('대화 리포트는 하루 1개가 무료예요 — 더 만들려면 chatlish+', 'One conversation report a day is free — get chatlish+ for more',
              ja: '会話レポートは1日1枚まで無料です — さらに作るには chatlish+', zh: '对话报告每天可免费生成 1 份 — 想要更多请用 chatlish+', tw: '對話報告每天可免費產生 1 份 — 想要更多請用 chatlish+'));
      return;
    }
    final pro = progress.tier.atLeast(Tier.pro);
    final picker = ImagePicker();
    final files = pro
        ? await picker.pickMultiImage(maxWidth: 1600, imageQuality: 80, limit: 3)
        : [await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80)].whereType<XFile>().toList();
    if (files.isEmpty) return;
    final shots = [for (final f in files.take(pro ? 3 : 1)) base64Encode(await f.readAsBytes())];
    reportService.generate(widget.lang, shots: shots);
  }

  String _day(DateTime d) =>
      '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';

  Widget _historyBar(List<ConversationReport> hist, ConversationReport r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                hist.length > 1
                    ? tr(
                        '지난 리포트',
                        'Past reports',
                        ja: '過去のレポート',
                        zh: '以往的报告',
                        tw: '過去的報告',
                        x: {
                          'ar': 'التقارير السابقة',
                          'de': 'Frühere Berichte',
                          'el': 'Προηγούμενες αναφορές',
                          'es': 'Informes anteriores',
                          'fa': 'گزارش‌های قبلی',
                          'fil': 'Mga nakaraang ulat',
                          'fr': 'Rapports précédents',
                          'hi': 'पिछली रिपोर्टें',
                          'hu': 'Korábbi jelentések',
                          'id': 'Laporan sebelumnya',
                          'it': 'Report precedenti',
                          'pl': 'Poprzednie raporty',
                          'pt': 'Relatórios anteriores',
                          'ru': 'Прошлые отчёты',
                          'th': 'รายงานก่อนหน้า',
                          'tr': 'Önceki raporlar',
                          'vi': 'Báo cáo trước đây',
                          'kk': 'Өткен есептер',
                          'km': 'របាយការណ៍មុនៗ',
                          'lo': 'ລາຍງານທີ່ຜ່ານມາ',
                          'mn': 'Өмнөх тайлангууд',
                          'ms': 'Laporan lepas',
                          'my': 'အရင် အစီရင်ခံစာများ',
                          'nl': 'Eerdere rapporten',
                          'uz': 'Oldingi hisobotlar',
                        },
                      )
                    : _day(r.at),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: _exporting ? null : () => _exportPdf(r),
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: Text(
                tr(
                  'PDF로 저장',
                  'Save as PDF',
                  ja: 'PDFで保存',
                  zh: '保存为 PDF',
                  tw: '儲存為 PDF',
                  x: {
                    'ar': 'حفظ بصيغة PDF',
                    'de': 'Als PDF speichern',
                    'el': 'Αποθήκευση ως PDF',
                    'es': 'Guardar como PDF',
                    'fa': 'ذخیره به‌صورت PDF',
                    'fil': 'I-save bilang PDF',
                    'fr': 'Enregistrer en PDF',
                    'hi': 'PDF के रूप में सहेजें',
                    'hu': 'Mentés PDF-ként',
                    'id': 'Simpan sebagai PDF',
                    'it': 'Salva come PDF',
                    'pl': 'Zapisz jako PDF',
                    'pt': 'Salvar como PDF',
                    'ru': 'Сохранить как PDF',
                    'th': 'บันทึกเป็น PDF',
                    'tr': 'PDF olarak kaydet',
                    'vi': 'Lưu thành PDF',
                    'kk': 'PDF ретінде сақтау',
                    'km': 'រក្សាទុកជា PDF',
                    'lo': 'ບັນທຶກເປັນ PDF',
                    'mn': 'PDF болгон хадгалах',
                    'ms': 'Simpan sebagai PDF',
                    'my': 'PDF အဖြစ် သိမ်းရန်',
                    'nl': 'Opslaan als PDF',
                    'uz': 'PDF sifatida saqlash',
                  },
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        if (hist.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < hist.length; i++)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(_day(hist[i].at)),
                      selected: hist[i].at == r.at,
                      onSelected: (_) => setState(() => _sel = i),
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tr(
              '리포트는 3개월 동안 보관돼요',
              'Reports are kept for 3 months',
              ja: 'レポートは3か月間保存されます',
              zh: '报告会保存 3 个月',
              tw: '報告會保存 3 個月',
              x: {
                'ar': 'تُحفظ التقارير لمدة 3 أشهر',
                'de': 'Berichte werden 3 Monate aufbewahrt',
                'el': 'Οι αναφορές διατηρούνται για 3 μήνες',
                'es': 'Los informes se guardan durante 3 meses',
                'fa': 'گزارش‌ها ۳ ماه نگه داشته می‌شوند',
                'fil': 'Itinatago ang mga ulat nang 3 buwan',
                'fr': 'Les rapports sont conservés 3 mois',
                'hi': 'रिपोर्टें 3 महीने तक रखी जाती हैं',
                'hu': 'A jelentéseket 3 hónapig őrizzük meg',
                'id': 'Laporan disimpan selama 3 bulan',
                'it': 'I report vengono conservati per 3 mesi',
                'pl': 'Raporty są przechowywane przez 3 miesiące',
                'pt': 'Os relatórios ficam guardados por 3 meses',
                'ru': 'Отчёты хранятся 3 месяца',
                'th': 'รายงานจะถูกเก็บไว้ 3 เดือน',
                'tr': 'Raporlar 3 ay saklanır',
                'vi': 'Báo cáo được lưu trong 3 tháng',
                'kk': 'Есептер 3 ай сақталады',
                'km': 'របាយការណ៍ត្រូវបានរក្សាទុក 3 ខែ',
                'lo': 'ລາຍງານຈະຖືກເກັບໄວ້ 3 ເດືອນ',
                'mn': 'Тайланг 3 сарын турш хадгална',
                'ms': 'Laporan disimpan selama 3 bulan',
                'my': 'အစီရင်ခံစာများကို 3 လ သိမ်းထားပါတယ်',
                'nl': 'Rapporten worden 3 maanden bewaard',
                'uz': 'Hisobotlar 3 oy saqlanadi',
              },
            ),
            style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    reportService.init().then((_) {
      if (mounted) setState(() {});
      reportService.resume(widget.lang); // 만들다 만 리포트가 있으면 이어서 받는다
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: reportService,
      builder: (context, _) {
        final hist = reportService.history(widget.lang);
        if (_sel >= hist.length) _sel = 0;
        final r = hist.isEmpty ? null : hist[_sel];
        if (reportService.arrived)
          Future.microtask(reportService.ackArrived); // 이 화면에서 보고 있으면 도착 표시는 끈다
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _makeCard(context, r),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: reportService.running ? null : _fromShots,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(tr('다른 앱 대화 캡처로 만들기', 'Make one from a chat screenshot', ja: '他のアプリの会話スクショから作成', zh: '用其他应用的聊天截图生成', tw: '用其他 App 的聊天截圖產生', x: {'ar': 'أنشئ تقريرًا من لقطة شاشة لمحادثة', 'de': 'Aus einem Chat-Screenshot erstellen', 'el': 'Δημιουργία από στιγμιότυπο συνομιλίας', 'es': 'Crear a partir de una captura de chat', 'fa': 'ساخت از اسکرین‌شات گفتگو', 'fil': 'Gumawa mula sa screenshot ng chat', 'fr': 'Créer à partir d’une capture de discussion', 'hi': 'चैट के स्क्रीनशॉट से बनाएँ', 'hu': 'Készítés csevegés képernyőképéből', 'id': 'Buat dari tangkapan layar obrolan', 'it': 'Crea da uno screenshot di chat', 'pl': 'Utwórz ze zrzutu ekranu czatu', 'pt': 'Criar a partir de uma captura de conversa', 'ru': 'Создать по скриншоту чата', 'th': 'สร้างจากภาพหน้าจอแชท', 'tr': 'Sohbet ekran görüntüsünden oluştur', 'vi': 'Tạo từ ảnh chụp màn hình trò chuyện', 'kk': 'Чат скриншотынан жасау', 'km': 'បង្កើតពីរូបថតអេក្រង់ការជជែក', 'lo': 'ສ້າງຈາກພາບໜ້າຈໍແຊັດ', 'mn': 'Чатын скриншотоос тайлан гаргах', 'ms': 'Buat daripada tangkapan skrin sembang', 'my': 'ချတ်စခရင်ရှော့ကနေ ပြုလုပ်ရန်', 'nl': 'Maak er een van een chatscreenshot', 'uz': 'Suhbat skrinshotidan yaratish'})),
                style: TextButton.styleFrom(foregroundColor: AppColors.teal, textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
            if (r != null) ...[
              const SizedBox(height: 14),
              _historyBar(hist, r),
              const SizedBox(height: 10),
              RepaintBoundary(
                key: _shotKey,
                child: Container(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _summaryCard(context, r),
                      if (r.improved.isNotEmpty) _improvedCard(r),
                      if (PointsService.hasRedo(r)) _redoCard(context, r),
                      if (r.corrections.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _label(
                          tr(
                            '이렇게 말하면 더 좋아요',
                            'Better ways to say it',
                            ja: 'もっと良い言い方',
                            zh: '更好的说法',
                            tw: '更好的說法',
                          ),
                        ),
                        for (final c in r.corrections) _correction(c),
                      ],
                      if (r.weaknesses.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _label(
                          tr(
                            '내 대화에서 찾은 약점',
                            'Weak points from your chats',
                            ja: '会話から見つけた弱点',
                            zh: '从你的对话中找到的弱点',
                            tw: '從你的對話中找到的弱點',
                          ),
                        ),
                        for (var i = 0; i < r.weaknesses.length; i++)
                          _weakness(context, i, r.weaknesses[i]),
                      ],
                      if (r.wanted.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _label(
                          tr(
                            '말하고 싶었던 표현 (음성으로 한 말)',
                            'What you wanted to say (from voice messages)',
                            ja: '言いたかった表現(音声メッセージから)',
                            zh: '你想说的表达(来自语音消息)',
                            tw: '你想說的表達(來自語音訊息)',
                          ),
                        ),
                        for (final w in r.wanted) _wanted(w),
                      ],
                      if (r.next.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _label(
                          tr(
                            '다음에 연습할 것',
                            'What to practice next',
                            ja: '次に練習すること',
                            zh: '接下来要练习的',
                            tw: '接下來要練習的',
                          ),
                        ),
                        _bullets(r.next, Icons.flag_outlined, AppColors.coral),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppColors.ink,
      ),
    ),
  );

  BoxDecoration get _box => BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.line),
  );

  Widget _makeCard(BuildContext context, ConversationReport? r) {
    final s = reportService;
    final mine = s.waitingCount(widget.lang); // 아직 리포트에 쓰지 않은, 직접 쓴 문장
    final String sub;
    if (s.queued) {
      final min = (s.eta / 60).ceil();
      sub = tr(
        '차례를 기다리는 중이에요(앞에 ${s.ahead}장, 약 $min분). 만들어지면 알려 드려요 — 다른 화면을 쓰거나 앱을 닫아도 됩니다. chatlish+ 는 기다리지 않고 바로 받아요.',
        'Your report is in line (${s.ahead} ahead, about $min min). We’ll let you know when it’s ready — you can use other screens or close the app. chatlish+ reports skip the line.',
        ja: '順番待ちです（前に${s.ahead}件、約$min分）。できたらお知らせします — ほかの画面を使ってもアプリを閉じても大丈夫です。chatlish+ は待たずにすぐ受け取れます。',
        zh: '正在排队（前面还有 ${s.ahead} 份，约 $min 分钟）。生成后会通知你 — 可以去用别的页面，也可以关闭应用。chatlish+ 无需排队，立即生成。',
        tw: '正在排隊（前面還有 ${s.ahead} 份，約 $min 分鐘）。產生後會通知你 — 可以使用其他頁面，也可以關閉 App。chatlish+ 不必排隊，立即產生。',
        /*L10N*/ x: {
          'ar':
              'تقريرك في قائمة الانتظار (قبلك ${s.ahead}، نحو $min دقيقة). سنخبرك عندما يجهز — يمكنك استخدام شاشات أخرى أو إغلاق التطبيق. تقارير chatlish+ تتخطى الانتظار.',
          'de':
              'Dein Bericht ist in der Warteschlange (${s.ahead} davor, etwa $min Min.). Wir sagen dir Bescheid, wenn er fertig ist — du kannst andere Bildschirme nutzen oder die App schließen. Berichte mit chatlish+ kommen ohne Wartezeit.',
          'el':
              'Η αναφορά σου είναι σε αναμονή (${s.ahead} πριν από σένα, περίπου $min λεπτά). Θα σε ειδοποιήσουμε όταν ετοιμαστεί — μπορείς να δεις άλλες οθόνες ή να κλείσεις την εφαρμογή. Οι αναφορές chatlish+ δεν περιμένουν στη σειρά.',
          'es':
              'Tu informe está en cola (${s.ahead} antes, unos $min min). Te avisaremos cuando esté listo — puedes usar otras pantallas o cerrar la app. Los informes de chatlish+ no hacen cola.',
          'fa':
              'گزارش شما در صف است (${s.ahead} نفر جلوتر، حدود $min دقیقه). وقتی آماده شد خبرتان می‌کنیم — می‌توانید به صفحه‌های دیگر بروید یا برنامه را ببندید. گزارش‌های chatlish+ بدون صف ساخته می‌شوند.',
          'fil':
              'Nakapila ang report mo (${s.ahead} ang nauuna, mga $min min). Sasabihan ka namin kapag ready na — puwede kang gumamit ng ibang screen o isara ang app. Hindi pumipila ang mga report ng chatlish+.',
          'fr':
              'Ton rapport est en file d’attente (${s.ahead} avant toi, environ $min min). On te prévient dès qu’il est prêt — tu peux utiliser d’autres écrans ou fermer l’app. Les rapports chatlish+ passent sans attendre.',
          'hi':
              'आपकी रिपोर्ट कतार में है (${s.ahead} आगे, लगभग $min मिनट)। तैयार होते ही हम बता देंगे — आप दूसरी स्क्रीन इस्तेमाल कर सकते हैं या ऐप बंद कर सकते हैं। chatlish+ रिपोर्ट को कतार में नहीं लगना पड़ता।',
          'hu':
              'A jelentésed sorban áll (${s.ahead} van előtted, kb. $min perc). Szólunk, ha elkészült — addig használhatsz más képernyőket, vagy be is zárhatod az appot. A chatlish+ jelentései soron kívül készülnek.',
          'id':
              'Laporanmu dalam antrean (${s.ahead} di depan, sekitar $min mnt). Kami kabari kalau sudah siap — kamu bisa membuka layar lain atau menutup aplikasi. Laporan chatlish+ tidak perlu antre.',
          'it':
              'Il tuo report è in coda (${s.ahead} davanti, circa $min min). Ti avvisiamo quando è pronto — puoi usare altre schermate o chiudere l\'app. I report di chatlish+ saltano la coda.',
          'pl':
              'Twój raport czeka w kolejce (przed nim: ${s.ahead}, ok. $min min). Damy znać, gdy będzie gotowy — możesz korzystać z innych ekranów albo zamknąć aplikację. Raporty chatlish+ omijają kolejkę.',
          'pt':
              'Seu relatório está na fila (${s.ahead} na frente, cerca de $min min). Avisamos quando estiver pronto — você pode usar outras telas ou fechar o app. Os relatórios do chatlish+ não pegam fila.',
          'ru':
              'Твой отчёт в очереди (впереди: ${s.ahead}, около $min мин). Сообщим, когда будет готов — можно открывать другие экраны или закрыть приложение. Отчёты chatlish+ делаются без очереди.',
          'th':
              'รายงานของคุณกำลังรอคิว (อีก ${s.ahead} คิว ประมาณ $min นาที) เราจะแจ้งเมื่อพร้อม — ใช้หน้าอื่นหรือปิดแอปได้เลย รายงานของ chatlish+ ไม่ต้องรอคิว',
          'tr':
              'Raporun sırada (önünde ${s.ahead} rapor var, yaklaşık $min dk). Hazır olunca haber vereceğiz — başka ekranları kullanabilir veya uygulamayı kapatabilirsin. chatlish+ raporları sıra beklemez.',
          'vi':
              'Báo cáo của bạn đang chờ đến lượt (còn ${s.ahead} báo cáo phía trước, khoảng $min phút). Chúng tôi sẽ báo khi xong — bạn có thể dùng màn hình khác hoặc đóng ứng dụng. Báo cáo của chatlish+ không phải chờ.',
              'kk': 'Есебіңіз кезекте (алда ${s.ahead}, шамамен $min мин). Дайын болғанда хабарлаймыз — басқа экрандарды қолдануға немесе қолданбаны жабуға болады. chatlish+ есептері кезексіз жасалады.',
              'km': 'របាយការណ៍របស់អ្នកកំពុងរង់ចាំតាមលំដាប់ (${s.ahead} នៅខាងមុខ ប្រហែល $min នាទី)។ យើងនឹងប្រាប់អ្នកពេលរួចរាល់ — អ្នកអាចប្រើអេក្រង់ផ្សេង ឬបិទកម្មវិធីបាន។ របាយការណ៍ chatlish+ មិនចាំបាច់រង់ចាំតាមលំដាប់ទេ។',
              'lo': 'ລາຍງານຂອງທ່ານກຳລັງລໍຖ້າຄິວ (ອີກ ${s.ahead} ຄິວ, ປະມານ $min ນາທີ) ພວກເຮົາຈະແຈ້ງເມື່ອພ້ອມ — ໃຊ້ໜ້າອື່ນ ຫຼື ປິດແອັບໄດ້ເລີຍ ລາຍງານຂອງ chatlish+ ບໍ່ຕ້ອງລໍຖ້າຄິວ',
              'mn': 'Таны тайлан дараалалд байна (өмнө нь ${s.ahead}, ойролцоогоор $min мин). Бэлэн болмогц мэдэгдэнэ — та бусад дэлгэцийг ашиглах эсвэл аппыг хааж болно. chatlish+ тайлан дараалалгүй гарна.',
              'ms': 'Laporan anda dalam giliran (${s.ahead} di hadapan, kira-kira $min min). Kami akan maklumkan apabila sedia — anda boleh menggunakan skrin lain atau menutup aplikasi. Laporan chatlish+ tidak perlu menunggu giliran.',
              'my': 'သင့်အစီရင်ခံစာ တန်းစီနေပါတယ် (ရှေ့မှာ ${s.ahead} ခု၊ $min မိနစ်ခန့်)။ အသင့်ဖြစ်ရင် အသိပေးပါမယ် — တခြားစခရင်တွေ သုံးနိုင်သလို အက်ပ်ကိုလည်း ပိတ်ထားနိုင်ပါတယ်။ chatlish+ အစီရင်ခံစာတွေက တန်းစီစရာမလိုပါ။',
              'nl': 'Je rapport staat in de wachtrij (${s.ahead} voor je, ongeveer $min min). Je hoort het als het klaar is — je kunt andere schermen gebruiken of de app sluiten. Rapporten met chatlish+ slaan de wachtrij over.',
              'uz': 'Hisobotingiz navbatda (oldinda ${s.ahead} ta, taxminan $min daqiqa). Tayyor boʻlgach xabar beramiz — boshqa ekranlardan foydalanishingiz yoki ilovani yopishingiz mumkin. chatlish+ hisobotlari navbatsiz tayyorlanadi.',
        } /*END*/,
      );
    } else if (s.running) {
      sub = tr(
        '대화를 분석하는 중… ${s.elapsed}초 (보통 1~3분. 앱을 나갔다 와도 이어서 받아요)',
        'Analyzing your chats… ${s.elapsed}s (usually 1–3 min. You can leave the app and come back.)',
        ja: '会話を分析中… ${s.elapsed}秒(通常1〜3分。アプリを離れても続きを受け取れます)',
        zh: '正在分析你的对话… ${s.elapsed}秒(通常 1–3 分钟。离开应用再回来也能继续接收)',
        tw: '正在分析你的對話… ${s.elapsed}秒(通常 1–3 分鐘。離開 App 再回來也能繼續接收)',
        /*L10N*/ x: {
          'ar':
              'جارٍ تحليل محادثاتك… ${s.elapsed} ث (عادةً 1–3 دقائق. يمكنك مغادرة التطبيق والعودة.)',
          'de':
              'Deine Chats werden analysiert… ${s.elapsed} s (meist 1–3 Min. Du kannst die App verlassen und zurückkommen.)',
          'el':
              'Αναλύονται οι συνομιλίες σου… ${s.elapsed} δ. (συνήθως 1–3 λεπτά. Μπορείς να βγεις από την εφαρμογή και να επιστρέψεις.)',
          'es':
              'Analizando tus chats… ${s.elapsed} s (suele tardar 1–3 min. Puedes salir de la app y volver.)',
          'fa':
              'در حال تحلیل گفت‌وگوها… ${s.elapsed} ثانیه (معمولاً ۱ تا ۳ دقیقه. می‌توانید از برنامه بیرون بروید و برگردید.)',
          'fil':
              'Ina-analyze ang mga chat mo… ${s.elapsed}s (karaniwang 1–3 min. Puwede kang umalis sa app at bumalik.)',
          'fr':
              'Analyse de tes discussions… ${s.elapsed} s (en général 1 à 3 min. Tu peux quitter l’app et revenir.)',
          'hi':
              'आपकी चैट का विश्लेषण हो रहा है… ${s.elapsed} सेकंड (आम तौर पर 1–3 मिनट। आप ऐप छोड़कर वापस आ सकते हैं।)',
          'hu':
              'Elemezzük a beszélgetéseidet… ${s.elapsed} mp (általában 1–3 perc. Kiléphetsz az appból, és visszajöhetsz.)',
          'id':
              'Menganalisis obrolanmu… ${s.elapsed} dtk (biasanya 1–3 mnt. Kamu bisa keluar dari aplikasi dan kembali lagi.)',
          'it':
              'Analisi delle tue chat… ${s.elapsed}s (di solito 1–3 min. Puoi uscire dall\'app e tornare.)',
          'pl':
              'Analizuję twoje rozmowy… ${s.elapsed} s (zwykle 1–3 min. Możesz wyjść z aplikacji i wrócić).',
          'pt':
              'Analisando suas conversas… ${s.elapsed}s (em geral 1–3 min. Você pode sair do app e voltar.)',
          'ru':
              'Разбираем твои чаты… ${s.elapsed} с (обычно 1–3 мин. Можно выйти из приложения и вернуться.)',
          'th':
              'กำลังวิเคราะห์แชตของคุณ… ${s.elapsed} วินาที (ปกติ 1–3 นาที ออกจากแอปแล้วกลับมาใหม่ได้)',
          'tr':
              'Sohbetlerin inceleniyor… ${s.elapsed} sn (genelde 1–3 dk. Uygulamadan çıkıp geri dönebilirsin.)',
          'vi':
              'Đang phân tích cuộc trò chuyện… ${s.elapsed} giây (thường mất 1–3 phút. Bạn có thể rời ứng dụng rồi quay lại.)',
              'kk': 'Чаттарыңыз талдануда… ${s.elapsed} с (әдетте 1–3 мин. Қолданбадан шығып, қайта оралуға болады.)',
              'km': 'កំពុងវិភាគការជជែករបស់អ្នក… ${s.elapsed} វិនាទី (ជាធម្មតា 1–3 នាទី។ អ្នកអាចចេញពីកម្មវិធី ហើយត្រឡប់មកវិញបាន។)',
              'lo': 'ກຳລັງວິເຄາະແຊັດຂອງທ່ານ… ${s.elapsed} ວິນາທີ (ປົກກະຕິ 1–3 ນາທີ ອອກຈາກແອັບແລ້ວກັບມາໃໝ່ໄດ້)',
              'mn': 'Чатыг тань шинжилж байна… ${s.elapsed} сек (ихэвчлэн 1–3 мин. Аппаас гараад буцаж ирж болно.)',
              'ms': 'Menganalisis sembang anda… ${s.elapsed} saat (biasanya 1–3 min. Anda boleh keluar dari aplikasi dan kembali semula.)',
              'my': 'သင့်ချတ်များကို ခွဲခြမ်းစိတ်ဖြာနေပါတယ်… ${s.elapsed} စက္ကန့် (ပုံမှန် 1–3 မိနစ်။ အက်ပ်ကနေ ထွက်ပြီး ပြန်လာနိုင်ပါတယ်။)',
              'nl': 'Je chats worden geanalyseerd… ${s.elapsed} s (meestal 1–3 min. Je kunt de app verlaten en terugkomen.)',
              'uz': 'Suhbatlaringiz tahlil qilinmoqda… ${s.elapsed} soniya (odatda 1–3 daqiqa. Ilovadan chiqib, qaytib kelishingiz mumkin.)',
        } /*END*/,
      );
    } else if (s.error != null) {
      sub = s.error!;
    } else {
      // 리포트 한 장 = 직접 쓴 문장 10개, 오래된 것부터. 대기 문장이 10개가 안 되면 몇 개 더 필요한지 알려 준다.
      const n = ReportService.batch;
      final wait = mine >= n
          ? tr(
              '새 문장 $mine개 대기 — 오래된 $n개로 다음 리포트를 만들어요',
              '$mine new sentences waiting — the oldest $n go into your next report',
              ja: '新しい文 $mine 件が待機中 — 古い順に $n 件で次のレポートを作ります',
              zh: '有 $mine 个新句子待分析 — 最早的 $n 个会用于下一份报告',
              tw: '有 $mine 個新句子待分析 — 最早的 $n 個會用於下一份報告',
              /*L10N*/ x: {
                'ar':
                    '$mine جملة جديدة بالانتظار — أقدم $n منها تدخل في تقريرك التالي',
                'de':
                    '$mine neue Sätze warten — die ältesten $n kommen in deinen nächsten Bericht',
                'el':
                    '$mine νέες προτάσεις σε αναμονή — οι $n παλαιότερες μπαίνουν στην επόμενη αναφορά σου',
                'es':
                    '$mine oraciones nuevas en espera — las $n más antiguas van a tu siguiente informe',
                'fa':
                    '$mine جملهٔ تازه در انتظار — $n جملهٔ قدیمی‌تر در گزارش بعدی می‌آید',
                'fil':
                    '$mine bagong pangungusap ang naghihintay — ang $n pinakaluma ang mapupunta sa susunod mong report',
                'fr':
                    '$mine nouvelles phrases en attente — les $n plus anciennes iront dans ton prochain rapport',
                'hi':
                    '$mine नए वाक्य इंतज़ार में — सबसे पुराने $n आपकी अगली रिपोर्ट में जाएँगे',
                'hu':
                    '$mine új mondat vár — a legrégebbi $n kerül a következő jelentésedbe',
                'id':
                    '$mine kalimat baru menunggu — $n yang terlama masuk ke laporan berikutnya',
                'it':
                    '$mine nuove frasi in attesa — le $n più vecchie entrano nel prossimo report',
                'pl':
                    'Czekają nowe zdania: $mine — najstarsze ($n) trafią do następnego raportu',
                'pt':
                    '$mine frases novas aguardando — as $n mais antigas entram no seu próximo relatório',
                'ru':
                    'Ждут новые предложения: $mine — самые старые $n войдут в следующий отчёт',
                'th':
                    'มีประโยคใหม่รออยู่ $mine ประโยค — $n ประโยคที่เก่าที่สุดจะอยู่ในรายงานถัดไป',
                'tr':
                    '$mine yeni cümle bekliyor — en eski $n tanesi sonraki raporuna girer',
                'vi':
                    '$mine câu mới đang chờ — $n câu cũ nhất sẽ vào báo cáo tiếp theo',
                    'kk': '$mine жаңа сөйлем күтуде — ең ескі $n сөйлем келесі есебіңізге кіреді',
                    'km': 'មានប្រយោគថ្មី $mine កំពុងរង់ចាំ — $n ចាស់ជាងគេនឹងចូលក្នុងរបាយការណ៍បន្ទាប់',
                    'lo': 'ມີປະໂຫຍກໃໝ່ລໍຖ້າຢູ່ $mine ປະໂຫຍກ — $n ປະໂຫຍກທຳອິດຈະຖືກນຳໄປສ້າງເປັນລາຍງານຕໍ່ໄປ',
                    'mn': '$mine шинэ өгүүлбэр хүлээж байна — хамгийн эртний $n нь дараагийн тайланд орно',
                    'ms': '$mine ayat baharu menunggu — $n yang paling lama dimasukkan ke laporan seterusnya',
                    'my': 'ဝါကျသစ် $mine ခု စောင့်နေပါတယ် — အဟောင်းဆုံး $n ခုက နောက်အစီရင်ခံစာထဲ ပါပါမယ်',
                    'nl': '$mine nieuwe zinnen wachten — de oudste $n komen in je volgende rapport',
                    'uz': '$mine ta yangi gap kutmoqda — eng eski $n tasi keyingi hisobotingizga kiradi',
              } /*END*/,
            )
          : tr(
              '새 문장 $mine개 · ${n - mine}개 더 쓰면 다음 리포트를 만들 수 있어요',
              '${mine == 1 ? '1 new sentence' : '$mine new sentences'} · write ${n - mine} more for your next report',
              ja: '新しい文 $mine 件 · あと ${n - mine} 件書くと次のレポートを作れます',
              zh: '新句子 $mine 个 · 再写 ${n - mine} 个就能生成下一份报告',
              tw: '新句子 $mine 個 · 再寫 ${n - mine} 個就能產生下一份報告',
            );
      if (r != null && s.needsUpgrade(widget.lang)) {
        sub = tr(
          '오늘 무료 1개를 만들었어요 — 더 만들려면 chatlish+\n$wait',
          "You've made today's free report — get chatlish+ for more\n$wait",
          ja: '今日の無料レポートを作成しました — さらに作るには chatlish+\n$wait',
          zh: '今天的免费报告已生成 — 想要更多请用 chatlish+\n$wait',
          tw: '今天的免費報告已產生 — 想要更多請用 chatlish+\n$wait',
          /*L10N*/ x: {
            'ar':
                'أنشأتَ تقرير اليوم المجاني — احصل على chatlish+ للمزيد\n$wait',
            'de':
                'Du hast den kostenlosen Bericht für heute erstellt — mehr gibt es mit chatlish+\n$wait',
            'el':
                'Έφτιαξες τη σημερινή δωρεάν αναφορά — πάρε το chatlish+ για περισσότερες\n$wait',
            'es':
                'Ya creaste el informe gratis de hoy — obtén chatlish+ para más\n$wait',
            'fa':
                'گزارش رایگان امروز را ساخته‌اید — برای گزارش بیشتر chatlish+ بگیرید\n$wait',
            'fil':
                'Nagawa mo na ang libreng report ngayong araw — kunin ang chatlish+ para sa higit pa\n$wait',
            'fr':
                'Tu as créé ton rapport gratuit du jour — passe à chatlish+ pour en avoir plus\n$wait',
            'hi':
                'आज की फ़्री रिपोर्ट बन चुकी है — और के लिए chatlish+ लें\n$wait',
            'hu':
                'A mai ingyenes jelentésed már elkészült — chatlish+ előfizetéssel többet kérhetsz\n$wait',
            'id':
                'Laporan gratis hari ini sudah dibuat — dapatkan chatlish+ untuk lebih banyak\n$wait',
            'it':
                'Hai già creato il report gratuito di oggi — passa a chatlish+ per averne altri\n$wait',
            'pl':
                'Dzisiejszy darmowy raport już zrobiony — po więcej wybierz chatlish+\n$wait',
            'pt':
                'Você já criou o relatório grátis de hoje — assine o chatlish+ para mais\n$wait',
            'ru':
                'Бесплатный отчёт на сегодня уже сделан — с chatlish+ можно больше\n$wait',
            'th':
                'คุณสร้างรายงานฟรีของวันนี้แล้ว — สมัคร chatlish+ เพื่อสร้างเพิ่ม\n$wait',
            'tr':
                'Bugünkü ücretsiz raporunu oluşturdun — daha fazlası için chatlish+ al\n$wait',
            'vi':
                'Bạn đã tạo báo cáo miễn phí hôm nay — dùng chatlish+ để tạo thêm\n$wait',
                'kk': 'Бүгінгі тегін есебіңізді жасадыңыз — көбірек жасау үшін chatlish+ алыңыз\n$wait',
                'km': 'អ្នកបានបង្កើតរបាយការណ៍ឥតគិតថ្លៃរបស់ថ្ងៃនេះហើយ — ជាវ chatlish+ ដើម្បីបង្កើតបន្ថែម\n$wait',
                'lo': 'ທ່ານສ້າງລາຍງານຟຣີຂອງມື້ນີ້ແລ້ວ — ສະໝັກ chatlish+ ເພື່ອສ້າງເພີ່ມ\n$wait',
                'mn': 'Өнөөдрийн үнэгүй тайлангаа гаргасан — илүүг авах бол chatlish+\n$wait',
                'ms': 'Anda sudah menjana laporan percuma hari ini — dapatkan chatlish+ untuk lebih banyak\n$wait',
                'my': 'ဒီနေ့အတွက် အခမဲ့အစီရင်ခံစာ ပြုလုပ်ပြီးပါပြီ — ထပ်လုပ်ဖို့ chatlish+ ရယူပါ\n$wait',
                'nl': 'Je hebt het gratis rapport van vandaag gemaakt — met chatlish+ krijg je er meer\n$wait',
                'uz': 'Bugungi bepul hisobotni yaratdingiz — koʻprogʻi uchun chatlish+ ga oʻting\n$wait',
          } /*END*/,
        );
      } else if (r != null) {
        final hm =
            '${r.at.hour.toString().padLeft(2, '0')}:${r.at.minute.toString().padLeft(2, '0')}';
        sub = tr(
          '${r.at.month}월 ${r.at.day}일 $hm · 문장 ${r.turns}개 분석\n$wait',
          '${_months[r.at.month - 1]} ${r.at.day}, $hm · ${r.turns} sentences analyzed\n$wait',
          ja: '${r.at.month}月${r.at.day}日 $hm · ${r.turns} 文を分析\n$wait',
          zh: '${r.at.month}月${r.at.day}日 $hm · 已分析 ${r.turns} 个句子\n$wait',
          tw: '${r.at.month}月${r.at.day}日 $hm · 已分析 ${r.turns} 個句子\n$wait',
          /*L10N*/ x: {
            'ar':
                '${r.at.day} ${_months[r.at.month - 1]}، $hm · تم تحليل ${r.turns} جملة\n$wait',
            'de':
                '${r.at.day}. ${_months[r.at.month - 1]}, $hm · ${r.turns} Sätze analysiert\n$wait',
            'el':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · αναλύθηκαν ${r.turns} προτάσεις\n$wait',
            'es':
                '${r.at.day} de ${_months[r.at.month - 1]}, $hm · ${r.turns} oraciones analizadas\n$wait',
            'fa':
                '${r.at.day} ${_months[r.at.month - 1]}، $hm · ${r.turns} جمله تحلیل شد\n$wait',
            'fil':
                '${_months[r.at.month - 1]} ${r.at.day}, $hm · ${r.turns} pangungusap ang na-analyze\n$wait',
            'fr':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} phrases analysées\n$wait',
            'hi':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} वाक्यों का विश्लेषण\n$wait',
            'hu':
                '${_months[r.at.month - 1]} ${r.at.day}., $hm · ${r.turns} mondat elemezve\n$wait',
            'id':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} kalimat dianalisis\n$wait',
            'it':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} frasi analizzate\n$wait',
            'pl':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · przeanalizowane zdania: ${r.turns}\n$wait',
            'pt':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} frases analisadas\n$wait',
            'ru':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · разобрано предложений: ${r.turns}\n$wait',
            'th':
                '${r.at.day} ${_months[r.at.month - 1]} $hm · วิเคราะห์ ${r.turns} ประโยค\n$wait',
            'tr':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} cümle incelendi\n$wait',
            'vi':
                '${r.at.day} ${_months[r.at.month - 1]}, $hm · đã phân tích ${r.turns} câu\n$wait',
                'kk': '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} сөйлем талданды\n$wait',
                'km': '${r.at.day} ${_months[r.at.month - 1]} $hm · វិភាគ ${r.turns} ប្រយោគ\n$wait',
                'lo': '${r.at.day} ${_months[r.at.month - 1]}, $hm · ວິເຄາະ ${r.turns} ປະໂຫຍກ\n$wait',
                'mn': '${_months[r.at.month - 1]} ${r.at.day}, $hm · ${r.turns} өгүүлбэр шинжилсэн\n$wait',
                'ms': '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} ayat dianalisis\n$wait',
                'my': '${_months[r.at.month - 1]} ${r.at.day} ရက်၊ $hm · ဝါကျ ${r.turns} ခု ခွဲခြမ်းစိတ်ဖြာပြီး\n$wait',
                'nl': '${r.at.day} ${_months[r.at.month - 1]}, $hm · ${r.turns} zinnen geanalyseerd\n$wait',
                'uz': '${r.at.day}-${_months[r.at.month - 1]}, $hm · ${r.turns} ta gap tahlil qilindi\n$wait',
          } /*END*/,
        );
      } else {
        sub = tr(
          '리포트 한 장은 내가 직접 쓴 문장 $n개로 만들어요\n$wait',
          'Each report is made from $n sentences you wrote yourself\n$wait',
          ja: 'レポート1枚は、自分で書いた文 $n 件から作ります\n$wait',
          zh: '每份报告由你自己写的 $n 个句子生成\n$wait',
          tw: '每份報告由你自己寫的 $n 個句子產生\n$wait',
          /*L10N*/ x: {
            'ar': 'يُعدّ كل تقرير من $n جمل كتبتها بنفسك\n$wait',
            'de':
                'Jeder Bericht entsteht aus $n Sätzen, die du selbst geschrieben hast\n$wait',
            'el':
                'Κάθε αναφορά φτιάχνεται από $n προτάσεις που έγραψες εσύ\n$wait',
            'es':
                'Cada informe se crea con $n oraciones que escribiste tú\n$wait',
            'fa':
                'هر گزارش از $n جمله‌ای که خودتان نوشته‌اید ساخته می‌شود\n$wait',
            'fil':
                'Ginagawa ang bawat report mula sa $n pangungusap na ikaw mismo ang sumulat\n$wait',
            'fr':
                'Chaque rapport est créé à partir de $n phrases que tu as écrites toi-même\n$wait',
            'hi': 'हर रिपोर्ट आपके ख़ुद लिखे $n वाक्यों से बनती है\n$wait',
            'hu': 'Minden jelentés $n általad írt mondatból készül\n$wait',
            'id':
                'Tiap laporan dibuat dari $n kalimat yang kamu tulis sendiri\n$wait',
            'it': 'Ogni report nasce da $n frasi scritte da te\n$wait',
            'pl':
                'Każdy raport powstaje z $n zdań napisanych przez ciebie\n$wait',
            'pt':
                'Cada relatório é feito com $n frases que você mesmo escreveu\n$wait',
            'ru':
                'Каждый отчёт делается из $n предложений, которые ты написал(а) сам(а)\n$wait',
            'th': 'รายงานแต่ละฉบับสร้างจาก $n ประโยคที่คุณเขียนเอง\n$wait',
            'tr': 'Her rapor, kendi yazdığın $n cümleden oluşturulur\n$wait',
            'vi': 'Mỗi báo cáo được tạo từ $n câu do chính bạn viết\n$wait',
            'kk': 'Әр есеп өзіңіз жазған $n сөйлемнен жасалады\n$wait',
            'km': 'របាយការណ៍នីមួយៗបង្កើតពីប្រយោគ $n ដែលអ្នកសរសេរខ្លួនឯង\n$wait',
            'lo': 'ລາຍງານແຕ່ລະສະບັບສ້າງຈາກ $n ປະໂຫຍກທີ່ທ່ານຂຽນເອງ\n$wait',
            'mn': 'Тайлан бүрийг таны өөрөө бичсэн $n өгүүлбэрээс гаргана\n$wait',
            'ms': 'Setiap laporan dibuat daripada $n ayat yang anda tulis sendiri\n$wait',
            'my': 'အစီရင်ခံစာတစ်ခုစီကို သင်ကိုယ်တိုင်ရေးတဲ့ ဝါကျ $n ခုနဲ့ ပြုလုပ်ပါတယ်\n$wait',
            'nl': 'Elk rapport wordt gemaakt van $n zinnen die je zelf hebt geschreven\n$wait',
            'uz': 'Har bir hisobot oʻzingiz yozgan $n ta gapdan tuziladi\n$wait',
          } /*END*/,
        );
      }
    }
    final can = !s.running && mine >= ReportService.minTurns;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r == null
                      ? tr(
                          '내 대화로 리포트 만들기',
                          'Make a report from your chats',
                          ja: '会話からレポートを作る',
                          zh: '用我的对话生成报告',
                          tw: '用我的對話產生報告',
                        )
                      : tr(
                          '내 대화 리포트',
                          'Your conversation report',
                          ja: '会話レポート',
                          zh: '我的对话报告',
                          tw: '我的對話報告',
                        ),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: s.error != null && !s.running
                        ? AppColors.coralDeep
                        : AppColors.inkSoft,
                  ),
                ),
                if (s.running) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: const LinearProgressIndicator(
                      minHeight: 4,
                      backgroundColor: AppColors.surfaceAlt,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: can
                ? () {
                    if (reportService.needsUpgrade(widget.lang)) {
                      showUpgradeSheet(
                        context,
                        trigger: tr(
                          '대화 리포트는 하루 1개가 무료예요 — 더 만들려면 chatlish+',
                          'One conversation report a day is free — get chatlish+ for more',
                          ja: '会話レポートは1日1枚まで無料です — さらに作るには chatlish+',
                          zh: '对话报告每天可免费生成 1 份 — 想要更多请用 chatlish+',
                          tw: '對話報告每天可免費產生 1 份 — 想要更多請用 chatlish+',
                        ),
                      );
                    } else {
                      reportService.generate(widget.lang);
                    }
                  }
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              r == null
                  ? tr('만들기', 'Create', ja: '作成', zh: '生成', tw: '產生')
                  : tr(
                      '다음 리포트',
                      'Next report',
                      ja: '次のレポート',
                      zh: '下一份报告',
                      tw: '下一份報告',
                    ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(BuildContext context, ConversationReport r) {
    final axes = [
      (
        'naturalness',
        tr('자연스러움', 'Naturalness', ja: '自然さ', zh: '自然度', tw: '自然度'),
        tr(
          '원어민이 실제 쓰는 표현인가',
          'Do native speakers really say it this way?',
          ja: 'ネイティブが実際にこう言う?',
          zh: '母语者真的会这么说吗?',
          tw: '母語人士真的會這樣說嗎?',
        ),
        AppColors.teal,
      ),
      (
        'utility',
        tr('활용도', 'Usefulness', ja: '活用度', zh: '实用度', tw: '實用度'),
        tr(
          '자주, 여러 상황에서 쓸 수 있는 표현인가',
          'Can you use it often, in many situations?',
          ja: 'いろいろな場面でよく使える?',
          zh: '能在很多场合经常用吗?',
          tw: '能在很多場合常常用嗎?',
        ),
        AppColors.indigo,
      ),
      (
        'learning',
        tr('학습 가치', 'Learning value', ja: '学習価値', zh: '学习价值', tw: '學習價值'),
        tr(
          '쉬운 형태를 넘어 다음 단계로 가고 있는가',
          'Are you moving past the easy forms?',
          ja: '簡単な形から一歩進めている?',
          zh: '有没有超越简单的表达形式?',
          tw: '有沒有超越簡單的表達形式?',
        ),
        AppColors.coral,
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _box,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (r.level.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.tealSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  tr(
                    '대화로 본 수준 ${r.level}',
                    'Level from your chats: ${r.level}',
                    ja: '会話から見たレベル: ${r.level}',
                    zh: '对话显示的水平:${r.level}',
                    tw: '對話顯示的程度:${r.level}',
                    /*L10N*/ x: {
                      'ar': 'مستواك من محادثاتك: ${r.level}',
                      'de': 'Niveau laut deinen Chats: ${r.level}',
                      'el': 'Επίπεδο από τις συνομιλίες σου: ${r.level}',
                      'es': 'Nivel según tus chats: ${r.level}',
                      'fa': 'سطح شما بر پایهٔ گفت‌وگوها: ${r.level}',
                      'fil': 'Level mula sa mga chat mo: ${r.level}',
                      'fr': 'Niveau d’après tes discussions : ${r.level}',
                      'hi': 'आपकी चैट से लेवल: ${r.level}',
                      'hu': 'Szinted a beszélgetéseid alapján: ${r.level}',
                      'id': 'Level dari obrolanmu: ${r.level}',
                      'it': 'Livello dalle tue chat: ${r.level}',
                      'pl': 'Poziom na podstawie rozmów: ${r.level}',
                      'pt': 'Nível pelas suas conversas: ${r.level}',
                      'ru': 'Уровень по твоим чатам: ${r.level}',
                      'th': 'ระดับจากแชตของคุณ: ${r.level}',
                      'tr': 'Sohbetlerine göre seviyen: ${r.level}',
                      'vi': 'Trình độ qua trò chuyện: ${r.level}',
                      'kk': 'Чаттарыңыз бойынша деңгей: ${r.level}',
                      'km': 'កម្រិតពីការជជែករបស់អ្នក៖ ${r.level}',
                      'lo': 'ລະດັບຈາກແຊັດຂອງທ່ານ: ${r.level}',
                      'mn': 'Таны чатаас гарсан түвшин: ${r.level}',
                      'ms': 'Tahap daripada sembang anda: ${r.level}',
                      'my': 'သင့်ချတ်များအရ အဆင့်: ${r.level}',
                      'nl': 'Niveau volgens je chats: ${r.level}',
                      'uz': 'Suhbatlaringiz boʻyicha daraja: ${r.level}',
                    } /*END*/,
                  ),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.tealDeep,
                  ),
                ),
              ),
            ),
          Text(
            r.summary,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.ink,
            ),
          ),
          if (r.hasAxes) ...[
            const SizedBox(height: 14),
            Text(
              tr('3축 평가', '3-axis rating', ja: '3軸評価', zh: '三维评分', tw: '三維評分'),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            for (final (k, label, sub, color) in axes)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            sub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ),
                        Text(
                          '${r.axisScore(k)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: r.axisScore(k) / 100,
                        minHeight: 5,
                        backgroundColor: AppColors.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    if (r.axisNote(k).isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        r.axisNote(k),
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              tr(
                '점수는 AI 가 이 대화만 보고 매긴 참고값이에요',
                'Scores are an AI estimate based only on these chats',
                ja: 'スコアはこの会話だけを見たAIの参考値です',
                zh: '分数是 AI 仅根据这些对话给出的参考值',
                tw: '分數是 AI 僅根據這些對話給出的參考值',
              ),
              style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              tr(
                '3축 평가는 "다시 만들기"를 누르면 나와요',
                'Make a new report to see the 3-axis rating',
                ja: '新しいレポートを作ると3軸評価が表示されます',
                zh: '生成新报告后即可查看三维评分',
                tw: '產生新報告後即可查看三維評分',
              ),
              style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
            ),
          ],
        ],
      ),
    );
  }

  /// 지난 리포트의 약점을 이번 대화에서 고쳤다(보너스 포인트).
  Widget _improvedCard(ConversationReport r) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.trending_up_rounded, color: AppColors.tealDeep, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${PT.improved()} · +${points.ptsOf('improved')}P', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
              const SizedBox(height: 4),
              Text(r.improved.join(' · '), style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.ink)),
            ]),
          ),
        ]),
      );

  /// 다시 해 보기(2026-12-20): 고친 문장을 다시 말하거나 쓰는 화면으로. 다 하면 포인트.
  Widget _redoCard(BuildContext context, ConversationReport r) {
    final n = PointsService.redoItems(r).length;
    final done = points.redone(r);
    return Tappable(
      key: const ValueKey('report_redo'),
      onTap: () => openScreen(context, (_) => RedoScreen(report: r, lang: widget.lang)).then((_) {
        if (mounted) setState(() {});
      }),
      child: Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: done ? null : const LinearGradient(colors: [AppColors.teal, AppColors.coral], begin: Alignment.centerLeft, end: Alignment.centerRight),
          color: done ? AppColors.surfaceAlt : null,
        ),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.replay_rounded, color: done ? AppColors.tealDeep : Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(done ? PT.redoDone() : PT.redo(), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: done ? AppColors.ink : Colors.white)),
              const SizedBox(height: 2),
              Text(PT.redoSub(n), style: TextStyle(fontSize: 12.5, height: 1.35, color: done ? AppColors.inkSoft : Colors.white)),
            ]),
          ),
          if (!done && !points.doneToday('redo'))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Text('+${points.ptsOf('redo')}P', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.coralDeep)),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: done ? AppColors.inkFaint : Colors.white),
        ]),
      ),
    );
  }

  Widget _correction(Map<String, dynamic> c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: _box,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${c['original'] ?? ''}',
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppColors.inkFaint,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${c['better'] ?? ''}',
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: AppColors.tealDeep,
            ),
          ),
          if ('${c['why'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${c['why']}',
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 모국어로 말해 번역된 음성 메시지 — 내가 한 말 → 학습 언어로 이렇게 → 기억할 점.
  Widget _wanted(Map<String, dynamic> w) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: _box,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if ('${w['native'] ?? ''}'.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.mic_none_rounded,
                    size: 14,
                    color: AppColors.inkFaint,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${w['native']}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 5),
          Text(
            '${w['target'] ?? ''}',
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: AppColors.tealDeep,
            ),
          ),
          if ('${w['tip'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              '${w['tip']}',
              style: const TextStyle(
                fontSize: 12,
                height: 1.45,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weakness(BuildContext context, int i, Map<String, dynamic> w) {
    final locked = i >= 2 && !progress.tier.atLeast(Tier.pro);
    return GestureDetector(
      onTap: locked
          ? () => showUpgradeSheet(
              context,
              trigger: tr(
                '약점이 더 발견됐어요 — chatlish+에서 전체 분석을 확인하세요',
                'We found more weak points — see the full analysis with chatlish+',
                ja: 'さらに弱点が見つかりました — chatlish+ で詳しい分析を確認しましょう',
                zh: '发现了更多弱点 — 用 chatlish+ 查看完整分析',
                tw: '發現了更多弱點 — 用 chatlish+ 查看完整分析',
              ),
            )
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: _box,
        child: locked
            ? Row(
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 16,
                    color: AppColors.inkFaint,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr(
                        'chatlish+에서 확인',
                        'See with chatlish+',
                        ja: 'chatlish+ で確認',
                        zh: '用 chatlish+ 查看',
                        tw: '用 chatlish+ 查看',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.purple,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.inkFaint,
                    size: 20,
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}. ${w['title'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${w['detail'] ?? ''}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  if ('${w['example'] ?? ''}'.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${w['example']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.tealDeep,
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _bullets(List<String> items, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _box,
      child: Column(
        children: [
          for (final t in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(icon, size: 15, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
