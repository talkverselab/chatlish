import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../l10n/multi_lang_strings.dart';
import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../search/seg_sheet.dart';
import '../../models/models.dart';
import '../../services/account_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../home/main_shell.dart';

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _controller = PageController();
  int _step = 0;
  // AI 친구 고르기 단계도 뺐다(2026-12-19 사용자 "ai 친구 첨부터 만드는거 없애고") — 끝나면 홈(언어 친구 또는 학습 탭)으로.
  static const _steps = 4; // MBTI 단계는 뺐다(2026-12-13) — 프로필 > 학습 설정 > 내 MBTI 에서 정한다

  void _next() {
    if (_step == _steps - 1) {
      appState.completeOnboarding(); // 다음 실행부터 메인 셸 직행
      account.refresh(); // 고른 언어를 계정에 알린다(언어 통계)
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 480),
          pageBuilder: (_, __, ___) => const MainShell(),
          transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
        ),
      );
      return;
    }
    _controller.nextPage(
        duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    _controller.previousPage(
        duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  bool get _canProceed {
    switch (_step) {
      case 1:
        return appState.targetLang != appState.nativeLang;
      case 2:
        return appState.goals.isNotEmpty;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(step: _step, total: _steps, onBack: _back),
            Expanded(
              child: AnimatedBuilder(
                animation: appState,
                builder: (context, _) => PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _step = i),
                  children: [
                    _LanguageStep(isNative: true),
                    _LanguageStep(isNative: false),
                    _GoalsStep(),
                    _LevelStep(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: AnimatedBuilder(
                animation: appState,
                builder: (context, _) => GradientButton(
                  label: _step == _steps - 1 ? tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始') : tr('계속', 'Continue', ja: '次へ', zh: '继续', tw: '繼續'),
                  icon: _step == _steps - 1 ? Icons.celebration_rounded : null,
                  enabled: _canProceed,
                  onTap: _next,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.step, required this.total, required this.onBack});
  final int step;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 24, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: (step + 1) / total),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: AppColors.line,
                  valueColor: const AlwaysStoppedAnimation(AppColors.coral),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text('${step + 1}/$total', style: AppType.micro),
        ],
      ),
    );
  }
}

/// Shared scaffold for a step: big title + subtitle + scrollable body.
class _StepShell extends StatelessWidget {
  const _StepShell({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}

bool _targetTouched = false; // 배울 언어를 한 번이라도 눌렀는지(첫 선택은 기본값을 바꾼다)

class _LanguageStep extends StatelessWidget {
  const _LanguageStep({required this.isNative});
  final bool isNative;

  @override
  Widget build(BuildContext context) {
    final selected = isNative ? appState.nativeLang : appState.targetLang;
    return _StepShell(
      title: isNative
          ? tr('모국어가 무엇인가요?', 'What\'s your language?',
              ja: 'あなたの母語は？', zh: '你的母语是什么？', tw: '你的母語是什麼？')
          : tr('어떤 언어를 배우고 싶나요?', 'Which language do you want to learn?',
              ja: 'どの言語を学びたいですか？', zh: '你想学哪种语言？', tw: '你想學哪種語言？'),
      subtitle: isNative
          ? tr('언어 친구에게 가르쳐 줄 언어예요.', 'This is the language you\'ll help your partners with.',
              ja: '言語交換の相手に教えてあげる言語です。', zh: '这是你教给语伴的语言。', tw: '這是你教給語伴的語言。') + '\n' + tr('UI와 번역이 이 언어로 맞춰져요.', 'The app and translations will use this language.',
              ja: 'アプリの表示と翻訳がこの言語になります。',
              zh: '应用界面和翻译将使用这种语言。',
              tw: 'App 介面和翻譯會使用這個語言。')
          : tr('이 언어를 쓰는 친구를 찾아 드려요.', 'We\'ll find partners who speak it.',
              ja: 'この言語を話す友達を探します。', zh: '我们会帮你找说这种语言的朋友。', tw: '我們會幫你找說這個語言的朋友。') + ' ' + ml('pick_multi') + '\n' + tr('채팅방마다 학습 언어를 명시해요. 이 언어로 입력한 발화만 평가·기록돼요.',
              'Each chat shows the language you\'re learning. Only what you say in that language is reviewed and saved.',
              ja: 'チャットごとに学習言語が表示されます。この言語で話した内容だけが評価・記録されます。',
              zh: '每个聊天都会标明学习语言。只有用这种语言说的话才会被评估和记录。',
              tw: '每個聊天都會標示學習語言。只有用這個語言說的話才會被評估和記錄。'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isNative && appState.targetLangs.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                ml('pick_count')
                    .replaceAll('{n}', '${appState.targetLangs.length}')
                    .replaceAll('{first}', Language.byCode(appState.targetLangs.first).native),
                key: const Key('onb_pick_count'),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.coral),
              ),
            ),
          for (final l in Language.all)
            if (isNative || l.code != appState.nativeLang)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LangRow(
                  lang: l,
                  selected: isNative ? selected == l.code : appState.targetLangs.contains(l.code),
                  order: isNative || appState.targetLangs.length < 2 ? 0 : appState.targetLangs.indexOf(l.code) + 1,
                  onTap: () {
                    if (isNative) return appState.setNative(l.code);
                    // 처음 누를 때는 기본으로 골라져 있던 언어를 바꾸고, 그 뒤로는 더하거나 뺀다.
                    if (!_targetTouched) {
                      _targetTouched = true;
                      if (!appState.targetLangs.contains(l.code)) return appState.setOnlyTarget(l.code);
                      return;
                    }
                    appState.toggleTarget(l.code);
                    if (appState.targetLang != appState.targetLangs.first) appState.setTarget(appState.targetLangs.first);
                  },
                ),
              ),
        ],
      ),
    );
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({required this.lang, required this.selected, required this.onTap, this.order = 0});
  final int order; // 여러 개 골랐을 때의 순서(0 = 표시 안 함)
  final Language lang;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      scale: 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(kRadiusMd),
          border: Border.all(
            color: selected ? AppColors.coral : AppColors.line,
            width: selected ? 1.6 : 1.2,
          ),
          boxShadow: selected ? AppColors.softShadow : null,
        ),
        child: Row(
          children: [
            LangFlag(lang: lang.code, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.native,
                      style: Theme.of(context).textTheme.titleMedium),
                  Text(lang.name, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutBack,
              child: order > 0
                  ? Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                      child: Text('$order', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white)),
                    )
                  : const Icon(Icons.check_circle_rounded,
                      color: AppColors.coral, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalsStep extends StatelessWidget {
  const _GoalsStep();

  @override
  Widget build(BuildContext context) {
    final lang = Language.byCode(appState.targetLang);
    return _StepShell(
      title: tr('무엇을 위해 배우나요?', 'What are you learning for?', ja: '何のために学びますか？', zh: '你学习的目的是什么？', tw: '你學習的目的是什麼？'),
      subtitle: tr('${lang.native} 학습에 맞는 시험·목적이에요. 1~3개 선택하면 AI 연습과 추천 문장이 맞춰져요.',
          'Exams and goals for ${lang.native}. Pick 1 to 3 and we\'ll tailor your AI practice and suggested lines.',
          ja: '${lang.native}の学習に合った試験・目的です。1〜3個選ぶと、AI練習とおすすめの文があなたに合わせて変わります。',
          zh: '适合学习${lang.native}的考试和目标。选择 1~3 个，AI 练习和推荐句子会随之调整。',
          tw: '適合學習${lang.native}的考試和目標。選擇 1~3 個，AI 練習和推薦句子會隨之調整。', /*L10N*/ x: {'ar': 'اختبارات وأهداف ${lang.native}. اختر من 1 إلى 3 وسنختار لك المدرّبين والاقتراحات المناسبة.', 'de': 'Prüfungen und Ziele für ${lang.native}. Wähle 1 bis 3 aus, dann stimmen wir Coaches und Vorschläge darauf ab.', 'el': 'Εξετάσεις και στόχοι για: ${lang.native}. Διάλεξε 1 έως 3 και θα σου ταιριάξουμε coaches και υποδείξεις.', 'es': 'Exámenes y metas para ${lang.native}. Elige de 1 a 3 y ajustaremos tus coaches y sugerencias.', 'fa': 'آزمون‌ها و هدف‌های ${lang.native}. ۱ تا ۳ مورد انتخاب کنید تا مربی‌ها و پیشنهادها را با شما هماهنگ کنیم.', 'fil': 'Mga exam at goal para sa ${lang.native}. Pumili ng 1 hanggang 3 at itutugma namin ang mga coach at suggestion mo.', 'fr': 'Examens et objectifs pour ${lang.native}. Choisis-en 1 à 3 et on adapte tes coachs et tes suggestions.', 'hi': '${lang.native} के एग्ज़ाम और लक्ष्य। 1 से 3 चुनें, हम उसी हिसाब से कोच और सुझाव देंगे।', 'hu': 'Vizsgák és célok ehhez: ${lang.native}. Válassz 1–3-at, és ezekhez igazítjuk a tanáraidat és a javaslatokat.', 'id': 'Ujian dan tujuan untuk ${lang.native}. Pilih 1 sampai 3, lalu kami sesuaikan pelatih dan saranmu.', 'it': 'Esami e obiettivi per ${lang.native}. Scegline da 1 a 3 e adatteremo coach e suggerimenti.', 'pl': 'Egzaminy i cele: ${lang.native}. Wybierz od 1 do 3, a dopasujemy trenerów i podpowiedzi.', 'pt': 'Provas e objetivos para ${lang.native}. Escolha de 1 a 3 e ajustamos seus coaches e sugestões.', 'ru': 'Экзамены и цели: ${lang.native}. Выбери от 1 до 3 — подберём коучей и подсказки.', 'th': 'การสอบและเป้าหมายสำหรับ${lang.native} เลือก 1–3 ข้อ แล้วเราจะจัดโค้ชและประโยคแนะนำให้เหมาะกับคุณ', 'tr': '${lang.native} için sınavlar ve hedefler. 1 ile 3 arasında seç; koçlarını ve önerilerini buna göre ayarlayalım.', 'vi': 'Các kỳ thi và mục tiêu cho ${lang.native}. Chọn 1 đến 3 mục, chúng tôi sẽ chọn huấn luyện viên và gợi ý phù hợp với bạn.', 'kk': '${lang.native} бойынша емтихандар мен мақсаттар. 1–3 таңдаңыз — коучтар мен ұсыныстарды соған сай іріктейміз.', 'km': 'ការប្រឡង និងគោលដៅសម្រាប់ ${lang.native}។ ជ្រើស 1 ដល់ 3 យើងនឹងផ្គូផ្គងគ្រូបង្វឹក និងការណែនាំឱ្យអ្នក។', 'lo': 'ການສອບເສັງ ແລະ ເປົ້າໝາຍສຳລັບ ${lang.native} ເລືອກ 1–3 ຂໍ້ ແລ້ວເຮົາຈະຈັດໂຄ້ຊ ແລະ ປະໂຫຍກແນະນຳໃຫ້ເໝາະກັບເຈົ້າ', 'mn': '${lang.native} хэлний шалгалт, зорилгууд. 1–3-ыг сонговол дасгалжуулагч, саналыг танд тааруулна.', 'ms': 'Ujian dan matlamat untuk ${lang.native}. Pilih 1 hingga 3 dan kami akan sesuaikan jurulatih serta cadangan anda.', 'my': '${lang.native} အတွက် စာမေးပွဲနဲ့ ရည်မှန်းချက်များ။ 1 ခုမှ 3 ခုအထိ ရွေးပါ၊ နည်းပြနဲ့ အကြံပြုချက်တွေကို သင်နဲ့ကိုက်အောင် စီစဉ်ပေးပါမယ်။', 'nl': 'Examens en doelen voor ${lang.native}. Kies er 1 tot 3 en we stemmen je coaches en suggesties erop af.', 'uz': '${lang.native} uchun imtihonlar va maqsadlar. 1–3 tasini tanlang — murabbiylar va tavsiyalarni shunga moslaymiz.'} /*END*/),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
       Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final g in Mock.goalsFor(appState.targetLang))
            PillChip(
              label: Mock.goalLabel(g.$1),
              selected: appState.goals.contains(g.$1),
              leading: Icon(g.$2,
                  size: 15,
                  color: appState.goals.contains(g.$1)
                      ? AppColors.coral
                      : AppColors.inkFaint),
              onTap: () => appState.toggleGoal(g.$1),
            ),
        ],
       ),
       // 나이대·성별(선택, 2026-12-13): 또래 AI 친구 찾기용. 폰에만 저장한다.
       const SizedBox(height: 30),
       Text(fs('age_q_title'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
       const SizedBox(height: 4),
       Text(fs('age_q_sub'), style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.inkSoft)),
       const SizedBox(height: 12),
       const SegPicker(),
      ]),
    );
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep();

  @override
  Widget build(BuildContext context) {
    final isOpic = appState.goals.contains('OPIc');
    final levels = isOpic
        ? [
            ('A1',
              tr('입문 · NL~NH', 'Beginner · NL–NH', ja: '入門 · NL〜NH', zh: '入门 · NL~NH', tw: '入門 · NL~NH'),
              tr('기초 단어와 짧은 표현 위주', 'Basic words and short phrases', ja: '基本的な単語と短いフレーズが中心', zh: '以基础词汇和简短表达为主', tw: '以基礎單字和簡短表達為主')),
            ('A2',
              tr('초급 · IL~IM2', 'Elementary · IL–IM2', ja: '初級 · IL〜IM2', zh: '初级 · IL~IM2', tw: '初級 · IL~IM2'),
              tr('익숙한 일상 주제를 문장으로 답해요', 'You answer in sentences on everyday topics', ja: '身近な日常の話題に文で答えられます', zh: '能用句子回答熟悉的日常话题', tw: '能用句子回答熟悉的日常話題')),
            ('B1',
              tr('중급 · IM3~IH', 'Intermediate · IM3–IH', ja: '中級 · IM3〜IH', zh: '中级 · IM3~IH', tw: '中級 · IM3~IH'),
              tr('문단 단위로 서사·묘사가 가능해요', 'You can narrate and describe in paragraphs', ja: '段落単位で説明や描写ができます', zh: '能以段落进行叙述和描写', tw: '能以段落進行敘述和描寫')),
            ('B2',
              tr('고급 · IH~AL', 'Advanced · IH–AL', ja: '上級 · IH〜AL', zh: '高级 · IH~AL', tw: '高級 · IH~AL'),
              tr('복잡한 상황도 유창하게 — OPIc 최고 등급대', 'Fluent even in complex situations — top OPIc range', ja: '複雑な場面でも流暢に — OPIcの最上位レベル', zh: '复杂情境也能流利应对 — OPIc 最高等级', tw: '複雜情境也能流利應對 — OPIc 最高等級')),
          ]
        : [
            ('A1',
              tr('입문', 'Beginner', ja: '入門', zh: '入门', tw: '入門'),
              tr('단어와 짧은 문장 위주', 'Words and short sentences', ja: '単語と短い文が中心', zh: '以单词和短句为主', tw: '以單字和短句為主')),
            ('A2',
              tr('초급', 'Elementary', ja: '初級', zh: '初级', tw: '初級'),
              tr('익숙한 주제로 간단히', 'Simple talk on familiar topics', ja: '身近な話題で簡単に', zh: '能简单聊熟悉的话题', tw: '能簡單聊熟悉的話題')),
            ('B1',
              tr('중급', 'Intermediate', ja: '中級', zh: '中级', tw: '中級'),
              tr('일상 대화가 가능해요', 'You can handle everyday conversation', ja: '日常会話ができます', zh: '能进行日常对话', tw: '能進行日常對話')),
            ('B2',
              tr('B2 이상', 'B2 and above', ja: 'B2以上', zh: 'B2 及以上', tw: 'B2 以上'),
              tr('복잡한 주제도 이해하고 원어민과 자연스럽고 유창하게 소통', 'You follow complex topics and talk naturally with native speakers', ja: '複雑な話題も理解し、ネイティブと自然で流暢に話せます', zh: '能理解复杂话题，与母语者自然流利地交流', tw: '能理解複雜話題，與母語人士自然流利地交流')),
          ];
    return _StepShell(
      title: tr('현재 실력은 어느 정도인가요?', 'What\'s your level right now?', ja: '今のレベルはどのくらいですか？', zh: '你现在的水平如何？', tw: '你現在的程度如何？'),
      // '30초 진단으로 자동 보정' 문구는 뺐다 — 그런 기능이 없다(2026-12-13). 수준은 학습 탭의 언어 단추에서 바꾼다.
      subtitle: (isOpic ? '${tr('OPIc 등급 기준이에요.', 'Based on OPIc levels.', ja: 'OPIcの等級基準です。', zh: '以 OPIc 等级为准。', tw: '以 OPIc 等級為準。', /*L10N*/ x: {'ar': 'وفقًا لمستويات OPIc.', 'de': 'Basierend auf den OPIc-Stufen.', 'el': 'Βάσει των επιπέδων του OPIc.', 'es': 'Según los niveles de OPIc.', 'fa': 'بر اساس سطوح OPIc.', 'fil': 'Batay sa mga antas ng OPIc.', 'fr': 'Selon les niveaux de l\'OPIc.', 'hi': 'OPIc स्तरों के आधार पर।', 'hu': 'Az OPIc szintjei alapján.', 'id': 'Berdasarkan level OPIc.', 'it': 'In base ai livelli OPIc.', 'pl': 'Na podstawie poziomów OPIc.', 'pt': 'Com base nos níveis do OPIc.', 'ru': 'По уровням OPIc.', 'th': 'อิงตามระดับของ OPIc', 'tr': 'OPIc seviyelerine göre.', 'vi': 'Theo các cấp độ OPIc.', 'kk': 'OPIc деңгейлері бойынша.', 'km': 'ផ្អែកលើកម្រិត OPIc។', 'lo': 'ອີງຕາມລະດັບ OPIc', 'mn': 'OPIc-ийн түвшнээр.', 'ms': 'Berdasarkan tahap OPIc.', 'my': 'OPIc အဆင့်များအပေါ် အခြေခံထားပါတယ်။', 'nl': 'Gebaseerd op OPIc-niveaus.', 'uz': 'OPIc darajalari asosida.'} /*END*/)} ' : '') +
          tr('지금 대충 골라도 괜찮아요. 나중에 언제든 바꿀 수 있어요.', 'A rough guess is fine — you can change it anytime.', ja: '今はざっくり選んで大丈夫です。あとでいつでも変更できます。', zh: '现在大概选一下就行，之后随时可以更改。', tw: '現在大概選一下就好，之後隨時都能更改。', /*L10N*/ x: {'ar': 'لا بأس باختيار تقريبي الآن، يمكنك تغييره في أي وقت.', 'de': 'Eine grobe Schätzung reicht – du kannst es jederzeit ändern.', 'el': 'Μια πρόχειρη επιλογή αρκεί — μπορείτε να την αλλάξετε οποτεδήποτε.', 'es': 'Basta con una idea aproximada; puedes cambiarlo cuando quieras.', 'fa': 'فعلاً یک انتخاب تقریبی کافی است؛ هر زمان بخواهید می‌توانید آن را تغییر دهید.', 'fil': 'Ayos lang ang tantiya muna — puwede mo itong baguhin anumang oras.', 'fr': 'Une estimation approximative suffit — vous pourrez la modifier à tout moment.', 'hi': 'अभी अंदाज़े से चुनना ठीक है — आप इसे कभी भी बदल सकते हैं।', 'hu': 'Most elég egy hozzávetőleges választás – bármikor módosíthatod.', 'id': 'Pilih kira-kira saja dulu — kamu bisa mengubahnya kapan saja.', 'it': 'Va bene anche una scelta approssimativa: puoi cambiarla in qualsiasi momento.', 'pl': 'Wystarczy przybliżony wybór — możesz go zmienić w każdej chwili.', 'pt': 'Pode escolher de forma aproximada — dá para mudar a qualquer momento.', 'ru': 'Можно выбрать приблизительно — изменить это можно в любой момент.', 'th': 'เลือกคร่าว ๆ ไปก่อนก็ได้ เปลี่ยนได้ทุกเมื่อ', 'tr': 'Şimdilik kabaca seçmen yeterli — istediğin zaman değiştirebilirsin.', 'vi': 'Bây giờ chọn đại khái cũng được — bạn có thể đổi bất cứ lúc nào.', 'kk': 'Шамамен таңдасаңыз да болады — кез келген уақытта өзгерте аласыз.', 'km': 'ជ្រើសប្រហែលៗក៏បាន — អ្នកអាចប្ដូរបានគ្រប់ពេល។', 'lo': 'ເລືອກໂດຍປະມານກໍໄດ້ — ປ່ຽນໄດ້ທຸກເມື່ອ', 'mn': 'Барагцаалж сонгоход болно — хүссэн үедээ өөрчилж болно.', 'ms': 'Anggaran kasar pun tidak mengapa — anda boleh menukarnya pada bila-bila masa.', 'my': 'ခန့်မှန်းရွေးလည်း ရပါတယ် — အချိန်မရွေး ပြောင်းနိုင်ပါတယ်။', 'nl': 'Een ruwe schatting is prima — je kunt het altijd aanpassen.', 'uz': 'Taxminan tanlasangiz ham boʻladi — istalgan vaqtda oʻzgartirishingiz mumkin.'} /*END*/),
      child: Column(
        children: [
          for (final lv in levels)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Tappable(
                scale: 0.98,
                onTap: () => appState.setLevel(lv.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(kRadiusMd),
                    border: Border.all(
                      color: appState.level == lv.$1 ? AppColors.teal : AppColors.line,
                      width: appState.level == lv.$1 ? 1.6 : 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: appState.level == lv.$1
                              ? AppColors.teal
                              : AppColors.tealSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(lv.$1,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: appState.level == lv.$1
                                  ? Colors.white
                                  : AppColors.tealDeep,
                            )),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(lv.$2, style: Theme.of(context).textTheme.titleMedium),
                            Text(lv.$3, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 학습자 본인의 MBTI(2026-11-30) — 네 축을 다 고르면 저장, 건너뛰어도 된다. 대화 상대가 말을 맞추는 데 쓴다.
class _MbtiStep extends StatefulWidget {
  const _MbtiStep({required this.onSkip});
  final VoidCallback onSkip;

  @override
  State<_MbtiStep> createState() => _MbtiStepState();
}

class _MbtiStepState extends State<_MbtiStep> {
  late final List<String?> _pick = appState.myMbti.length == 4 ? appState.myMbti.split('') : [null, null, null, null];

  static List<(String, String, String, String)> get _axes => [
        ('E', tr('외향', 'Extravert', ja: '外向', zh: '外向', tw: '外向'), 'I', tr('내향', 'Introvert', ja: '内向', zh: '内向', tw: '內向')),
        ('S', tr('감각', 'Sensing', ja: '感覚', zh: '实感', tw: '實感'), 'N', tr('직관', 'Intuitive', ja: '直観', zh: '直觉', tw: '直覺')),
        ('T', tr('사고', 'Thinking', ja: '思考', zh: '思考', tw: '思考'), 'F', tr('감정', 'Feeling', ja: '感情', zh: '情感', tw: '情感')),
        ('J', tr('판단', 'Judging', ja: '判断', zh: '判断', tw: '判斷'), 'P', tr('인식', 'Perceiving', ja: '知覚', zh: '感知', tw: '感知')),
      ];

  void _set(int i, String v) {
    setState(() => _pick[i] = v);
    appState.setMyMbti(_pick.every((e) => e != null) ? _pick.join() : '');
  }

  @override
  Widget build(BuildContext context) {
    final done = _pick.every((e) => e != null);
    return _StepShell(
      title: tr('MBTI를 알려 주세요', 'What’s your MBTI?', ja: 'MBTIを教えてください', zh: '你的 MBTI 是什么？', tw: '你的 MBTI 是什麼？'),
      subtitle: tr('대화 상대가 나에게 맞는 화제와 말투를 고르는 데 써요. 몰라도 괜찮아요 — 건너뛸 수 있어요.',
          'Your chat partners use it to pick topics and a tone that suit you. Not sure? You can skip this.',
          ja: '会話の相手が、あなたに合う話題や話し方を選ぶのに使います。わからなければスキップできます。',
          zh: '聊天对象会据此选择适合你的话题和语气。不清楚也没关系，可以跳过。',
          tw: '聊天對象會據此選擇適合你的話題和語氣。不清楚也沒關係，可以跳過。'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  for (final (letter, label) in [(_axes[i].$1, _axes[i].$2), (_axes[i].$3, _axes[i].$4)])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Tappable(
                          onTap: () => _set(i, letter),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: _pick[i] == letter ? AppColors.tealSoft : AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _pick[i] == letter ? AppColors.teal : AppColors.line, width: _pick[i] == letter ? 1.6 : 1),
                            ),
                            child: Column(
                              children: [
                                Text(letter, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _pick[i] == letter ? AppColors.tealDeep : AppColors.ink)),
                                const SizedBox(height: 2),
                                Text(label, style: TextStyle(fontSize: 12.5, color: _pick[i] == letter ? AppColors.tealDeep : AppColors.inkSoft)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          if (done)
            Center(
              child: Text(_pick.join(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 2, color: AppColors.tealDeep)),
            ),
          const SizedBox(height: 10),
          Center(
            child: Tappable(
              onTap: widget.onSkip,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(
                  tr('잘 모르겠어요 · 건너뛰기', 'Not sure · Skip', ja: 'わからない · スキップ', zh: '不清楚 · 跳过', tw: '不清楚 · 跳過'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.inkSoft, decoration: TextDecoration.underline),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonaStep extends StatelessWidget {
  const _PersonaStep();

  @override
  Widget build(BuildContext context) {
    // 시험 목표가 있으면 코치를 맨 위로, 아니면 학습언어 친구를 맨 위로.
    final hasExam = appState.goals
        .intersection({'TOEIC', 'TOEFL', 'OPIc', 'OPI'}).isNotEmpty;
    // 배우는 언어와 맞는 상대만 보여 준다(2026-12-13 — 영어를 배우는데 한국어·일본어 친구가 같이 나왔다). 코치는 어느 언어든 맡는다.
    final ordered = [
      for (final p in Mock.personas)
        if (p.id == 'coach' || appState.targetLangs.contains(p.targetLang)) p
    ]..sort((a, b) {
        int rank(Persona p) {
          if (p.id == 'coach') return hasExam ? 0 : 9;
          return p.targetLang == appState.targetLang ? 1 : 5;
        }
        return rank(a).compareTo(rank(b));
      });
    return _StepShell(
      title: tr('첫 대화 연습 상대를 골라보세요', 'Pick your first chat partner', ja: '最初の練習相手を選びましょう', zh: '选择你的第一个练习对象', tw: '選擇你的第一個練習對象'),
      subtitle: tr('코치는 시험을 출제·코칭하고, 친구들은 자기 언어로 일상 수다를 떨어요.',
          'Coaches set questions and guide you. Friends just chat about everyday life in their language.',
          ja: 'コーチは問題を出して指導し、フレンドは自分の言語で日常のおしゃべりをします。',
          zh: '教练出题并指导你，朋友们用自己的语言和你闲聊日常。',
          tw: '教練出題並指導你，朋友們用自己的語言和你閒聊日常。'),
      child: Column(
        children: [
          for (final p in ordered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Tappable(
                scale: 0.98,
                onTap: () => appState.setPersona(p),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(kRadiusLg),
                    border: Border.all(
                      color: appState.persona.id == p.id ? p.accent : AppColors.line,
                      width: appState.persona.id == p.id ? 1.8 : 1.2,
                    ),
                    boxShadow: appState.persona.id == p.id ? AppColors.softShadow : null,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: p.gradient),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(p.icon, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (p.id != 'coach') ...[
                                  LangFlag(lang: p.targetLang, size: 14, ring: false),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: Text('${p.name} · ${p.tagline}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context).textTheme.titleMedium),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(p.toneUi, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      AnimatedScale(
                        scale: appState.persona.id == p.id ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutBack,
                        child: Icon(Icons.check_circle_rounded, color: p.accent, size: 22),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// local radius shorthands
const double kRadiusMd = 16;
const double kRadiusLg = 22;
