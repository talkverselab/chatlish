import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../data/persona_tags.dart';
import '../../l10n/multi_lang_strings.dart';
import '../../l10n/find_strings.dart';
import '../../l10n/tr.dart';
import '../search/seg_sheet.dart';
import '../../models/models.dart';
import '../../services/account_service.dart';
import '../../services/people_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../home/main_shell.dart';
import '../people/person_widgets.dart' show avatarIcons, toast;

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _controller = PageController();
  int _step = 0;

  // 언어 교환이 열려 있으면 온보딩이 곧 "언어 친구 프로필 만들기"다(2026-12-27 사용자 결정):
  // 모국어 → 배우는 언어 → 수준 → 이름·생년월 → 관심사·규칙 동의. 끝나면 프로필이 만들어진 채 홈(찾기·지도)으로 간다.
  // 꺼져 있으면 예전 네 단계(모국어·배우는 언어·목표·수준) 그대로.
  // AI 친구 고르기·MBTI 단계는 예전에 뺐다(2026-12-19·12-13).
  bool _profileMode = account.peopleEnabled && !people.hasProfile;
  int get _steps => _profileMode ? 5 : 4;

  final _name = TextEditingController();
  final Set<String> _tags = {};
  int? _year, _month; // 기본값 없음 — 본인이 골라야 한다
  bool _agreed = false, _busy = false, _ageNotice = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _name.addListener(_nameChanged);
    account.addListener(_accountChanged);
  }

  void _nameChanged() {
    if (mounted) setState(() => _nameError = null);
  }

  /// 첫 실행에서는 서버 스위치(/api/me)가 온보딩 도중에 도착할 수 있다.
  /// 두 흐름의 앞 두 단계는 같으므로 그 안에서만 흐름을 바꾼다(뒤에서는 단계가 뒤섞이지 않게 고정).
  void _accountChanged() {
    if (!mounted || _step > 1 || _busy) return;
    final m = account.peopleEnabled && !people.hasProfile;
    if (m != _profileMode) setState(() => _profileMode = m);
  }

  bool get _nameOk {
    final n = _name.text.trim().characters.length;
    return n >= 2 && n <= 24;
  }

  /// 고른 생년월로 본 만 나이가 18세 미만인지(프로필 고치기 화면과 같은 셈법 — 최종 판단은 서버).
  bool get _localMinor {
    if (_year == null || _month == null) return false;
    final now = DateTime.now();
    var age = now.year - _year!;
    if (now.month <= _month!) age -= 1;
    return age < 18;
  }

  void _next() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_profileMode) {
      // 18세 미만이면 언어 교환 규칙 동의를 묻지 않고 바로 서버에 알린다(서버가 메뉴를 숨긴다).
      if (_step == 3 && _localMinor) {
        _finish(agreed: false);
        return;
      }
      if (_step == _steps - 1) {
        _finish(agreed: true);
        return;
      }
    } else if (_step == _steps - 1) {
      _enterApp();
      return;
    }
    _controller.nextPage(
        duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
  }

  /// 온보딩을 마치고 홈으로. 언어 교환이 열려 있으면 첫 탭이 찾기·지도다(AI 방을 자동으로 열지 않는다).
  void _enterApp() {
    if (_profileMode && _nameOk) appState.displayName = _name.text.trim(); // 폰의 내 이름(프로필 탭)
    appState.completeOnboarding(); // 다음 실행부터 메인 셸 직행
    account.refresh(); // 고른 언어를 계정에 알린다(언어 통계)
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 480),
        pageBuilder: (_, __, ___) => const MainShell(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  int _saveFails = 0;

  /// 프로필 저장이 연결 문제로 실패했다. 처음이면 안내하고 그 단계에 머문다(true), 두 번째부터는 그냥 들어간다(false).
  bool _saveFailed() {
    if (++_saveFails > 1) return false;
    setState(() => _busy = false);
    toast(context, tr('연결하지 못했어요 — 한 번 더 눌러 주세요', 'Couldn’t connect — please tap once more',
        ja: '接続できませんでした — もう一度押してください', zh: '连接失败 — 请再点一次', tw: '連線失敗 — 請再點一次'));
    return true;
  }

  /// 언어 친구 프로필을 만들고 홈으로. 사진·사진인증·도시·소개·성별은 여기서 묻지 않는다(첫 인사 전에 받는다).
  Future<void> _finish({required bool agreed}) async {
    if (_busy || !_nameOk || _year == null || _month == null) return;
    setState(() => _busy = true);
    try {
      await people
          .saveProfile(
            name: _name.text.trim(),
            birthYm: _year! * 100 + _month!,
            native: appState.nativeLang,
            learning: appState.targetLang,
            learningMore: appState.targetLangs.where((c) => c != appState.targetLang && c != appState.nativeLang).take(4).toList(),
            level: appState.level,
            bio: '',
            interests: _tags.take(8).toList(),
            fluent: const [],
            country: '',
            city: '',
            avatar: Random().nextInt(avatarIcons.length),
            showMap: true,
            agreed: agreed,
          )
          .timeout(const Duration(seconds: 25));
    } on PeopleError catch (e) {
      if (!mounted) return;
      if (e.limit == 'age') {
        // 만 18세 미만 → 서버가 이 계정의 언어 교환 메뉴를 숨긴다. 오류가 아니라 안내로 보여 주고 AI 연습으로 이어 간다.
        try {
          await account.refresh().timeout(const Duration(seconds: 8));
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _busy = false;
          _ageNotice = true;
        });
        return;
      }
      if (e.limit == 'blocked') {
        // 이름에 쓸 수 없는 표현 → 넘어가지 않고 이름을 고치게 한다.
        final msg = tr('이 이름은 쓸 수 없어요. 다른 이름으로 바꿔 주세요.', 'This name can\'t be used. Please choose another one.',
            ja: 'この名前は使えません。別の名前にしてください。', zh: '这个名字无法使用，请换一个。', tw: '這個名字無法使用，請換一個。');
        setState(() {
          _busy = false;
          _nameError = msg;
        });
        toast(context, msg);
        if (_step != 3) {
          _controller.animateToPage(3, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
        }
        return;
      }
      if (!agreed && e.limit != 'offline') {
        // 폰과 서버의 나이 셈이 달라진 경계(생일 달): 성인으로 판정됐으니 남은 단계(관심사·동의)를 마저 받는다.
        setState(() => _busy = false);
        _controller.nextPage(duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic);
        return;
      }
      // 연결 실패 등: 한 번은 이 자리에 머물러 다시 누르게 한다(입력이 버려지지 않게). 두 번째도 실패하면 앱으로 —
      // 언어 친구 탭이 프로필 만들기를 다시 권한다.
      if (_saveFailed()) return;
    } catch (_) {
      if (!mounted) return;
      if (_saveFailed()) return; // 시간 초과 등도 같다.
    }
    if (!mounted) return;
    _enterApp();
  }

  void _back() {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    _controller.previousPage(
        duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  bool get _canProceed {
    if (_busy) return false;
    if (_step == 1) return appState.targetLang != appState.nativeLang;
    if (!_profileMode) return _step != 2 || appState.goals.isNotEmpty;
    if (_step == 3) return _nameOk && _year != null && _month != null;
    if (_step == 4) return _agreed;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_ageNotice) return _AgeNotice(onContinue: _enterApp);
    final last = _step == _steps - 1;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(step: _step, total: _steps, onBack: _back),
            Expanded(
              child: AbsorbPointer(
                absorbing: _busy,
                child: AnimatedBuilder(
                  animation: appState,
                  builder: (context, _) => PageView(
                    controller: _controller,
                    physics: const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _step = i),
                    children: _profileMode
                        ? [
                            // const 를 붙이지 말 것 — 같은 인스턴스면 appState 가 바뀌어도 다시 그리지 않는다.
                            _LanguageStep(isNative: true),
                            _LanguageStep(isNative: false),
                            _LevelStep(),
                            _AboutStep(
                              name: _name,
                              nameError: _nameError,
                              year: _year,
                              month: _month,
                              onYear: (v) => setState(() => _year = v),
                              onMonth: (v) => setState(() => _month = v),
                            ),
                            _InterestsStep(
                              tags: _tags,
                              agreed: _agreed,
                              onTag: (k) => setState(() {
                                if (_tags.contains(k)) {
                                  _tags.remove(k);
                                } else if (_tags.length < 8) {
                                  _tags.add(k);
                                } else {
                                  toast(context, tr('8개까지 고를 수 있어요', 'You can choose up to 8', ja: '8個まで選べます', zh: '最多可选 8 个', tw: '最多可選 8 個'));
                                }
                              }),
                              onAgree: (v) => setState(() => _agreed = v),
                            ),
                          ]
                        : [
                            _LanguageStep(isNative: true),
                            _LanguageStep(isNative: false),
                            _GoalsStep(),
                            _LevelStep(),
                          ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: AnimatedBuilder(
                animation: appState,
                builder: (context, _) => GradientButton(
                  key: last ? const ValueKey('onb_finish') : null,
                  label: _busy
                      ? tr('처리 중…', 'Working…', ja: '処理中…', zh: '处理中…', tw: '處理中…')
                      : last
                          ? tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始')
                          : tr('계속', 'Continue', ja: '次へ', zh: '继续', tw: '繼續'),
                  icon: last && !_busy ? Icons.celebration_rounded : null,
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
    account.removeListener(_accountChanged);
    _name.dispose();
    _controller.dispose();
    super.dispose();
  }
}

/// 만 18세 미만에게 보여 주는 안내(오류가 아님): 언어 교환은 18세부터, 지금은 AI 연습으로 시작.
class _AgeNotice extends StatelessWidget {
  const _AgeNotice({required this.onContinue});
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Container(
                key: const ValueKey('onb_age_notice'),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(kRadiusLg)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.auto_awesome_rounded, color: AppColors.tealDeep, size: 28),
                    const SizedBox(height: 14),
                    Text(
                        tr('AI 연습부터 시작해요', 'Let\'s start with AI practice',
                            ja: 'まずはAI練習から始めましょう', zh: '先从 AI 练习开始吧', tw: '先從 AI 練習開始吧'),
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 10),
                    Text(
                        tr('사람과의 언어 교환은 만 18세부터 쓸 수 있어요. 그때까지는 AI 친구·코치와 마음껏 대화하며 연습할 수 있어요.',
                            'Language exchange with people opens at 18. Until then, you can chat and practice as much as you like with AI friends and coaches.',
                            ja: '人との言語交換は18歳からご利用いただけます。それまではAIフレンド・コーチと好きなだけ会話して練習できます。',
                            zh: '与真人的语言交换需年满 18 岁才能使用。在那之前，你可以尽情和 AI 朋友、教练聊天练习。',
                            tw: '與真人的語言交換需年滿 18 歲才能使用。在那之前，你可以盡情和 AI 朋友、教練聊天練習。'),
                        style: const TextStyle(fontSize: 15, height: 1.55, color: AppColors.ink)),
                  ],
                ),
              ),
              const Spacer(flex: 2),
              GradientButton(
                key: const ValueKey('onb_age_continue'),
                label: tr('AI 연습 시작하기', 'Start AI practice', ja: 'AI練習を始める', zh: '开始 AI 练习', tw: '開始 AI 練習'),
                onTap: onContinue,
              ),
            ],
          ),
        ),
      ),
    );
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
          tw: '適合學習${lang.native}的考試和目標。選擇 1~3 個，AI 練習和推薦句子會隨之調整。', /*L10N*/ x: {'ar': 'اختبارات وأهداف ${lang.native}. اختر من 1 إلى 3 وسنختار لك المدرّبين والاقتراحات المناسبة.', 'de': 'Prüfungen und Ziele für ${lang.native}. Wähle 1 bis 3 aus, dann stimmen wir Coaches und Vorschläge darauf ab.', 'el': 'Εξετάσεις και στόχοι για: ${lang.native}. Διάλεξε 1 έως 3 και θα σου ταιριάξουμε coaches και υποδείξεις.', 'es': 'Exámenes y metas para ${lang.native}. Elige de 1 a 3 y ajustaremos tus coaches y sugerencias.', 'fa': 'آزمون‌ها و هدف‌های ${lang.native}. ۱ تا ۳ مورد انتخاب کنید تا مربی‌ها و پیشنهادها را با شما هماهنگ کنیم.', 'fil': 'Mga exam at goal para sa ${lang.native}. Pumili ng 1 hanggang 3 at itutugma namin ang mga coach at suggestion mo.', 'fr': 'Examens et objectifs pour ${lang.native}. Choisis-en 1 à 3 et on adapte tes coachs et tes suggestions.', 'hi': '${lang.native} के एग्ज़ाम और लक्ष्य। 1 से 3 चुनें, हम उसी हिसाब से कोच और सुझाव देंगे।', 'hu': 'Vizsgák és célok ehhez: ${lang.native}. Válassz 1–3-at, és ezekhez igazítjuk a tanáraidat és a javaslatokat.', 'id': 'Ujian dan tujuan untuk ${lang.native}. Pilih 1 sampai 3, lalu kami sesuaikan pelatih dan saranmu.', 'it': 'Esami e obiettivi per ${lang.native}. Scegline da 1 a 3 e adatteremo coach e suggerimenti.', 'kk': '${lang.native} бойынша емтихандар мен мақсаттар. 1–3 таңдаңыз — коучтар мен ұсыныстарды соған сай іріктейміз.', 'km': 'ការប្រឡង និងគោលដៅសម្រាប់ ${lang.native}។ ជ្រើស 1 ដល់ 3 យើងនឹងផ្គូផ្គងគ្រូបង្វឹក និងការណែនាំឱ្យអ្នក។', 'lo': 'ການສອບເສັງ ແລະ ເປົ້າໝາຍສຳລັບ ${lang.native} ເລືອກ 1–3 ຂໍ້ ແລ້ວເຮົາຈະຈັດໂຄ້ຊ ແລະ ປະໂຫຍກແນະນຳໃຫ້ເໝາະກັບເຈົ້າ', 'mn': '${lang.native} хэлний шалгалт, зорилгууд. 1–3-ыг сонговол дасгалжуулагч, саналыг танд тааруулна.', 'ms': 'Ujian dan matlamat untuk ${lang.native}. Pilih 1 hingga 3 dan kami akan sesuaikan jurulatih serta cadangan anda.', 'my': '${lang.native} အတွက် စာမေးပွဲနဲ့ ရည်မှန်းချက်များ။ 1 ခုမှ 3 ခုအထိ ရွေးပါ၊ နည်းပြနဲ့ အကြံပြုချက်တွေကို သင်နဲ့ကိုက်အောင် စီစဉ်ပေးပါမယ်။', 'nl': 'Examens en doelen voor ${lang.native}. Kies er 1 tot 3 en we stemmen je coaches en suggesties erop af.', 'pl': 'Egzaminy i cele: ${lang.native}. Wybierz od 1 do 3, a dopasujemy trenerów i podpowiedzi.', 'pt': 'Provas e objetivos para ${lang.native}. Escolha de 1 a 3 e ajustamos seus coaches e sugestões.', 'ru': 'Экзамены и цели: ${lang.native}. Выбери от 1 до 3 — подберём коучей и подсказки.', 'th': 'การสอบและเป้าหมายสำหรับ${lang.native} เลือก 1–3 ข้อ แล้วเราจะจัดโค้ชและประโยคแนะนำให้เหมาะกับคุณ', 'tr': '${lang.native} için sınavlar ve hedefler. 1 ile 3 arasında seç; koçlarını ve önerilerini buna göre ayarlayalım.', 'uz': '${lang.native} uchun imtihonlar va maqsadlar. 1–3 tasini tanlang — murabbiylar va tavsiyalarni shunga moslaymiz.', 'vi': 'Các kỳ thi và mục tiêu cho ${lang.native}. Chọn 1 đến 3 mục, chúng tôi sẽ chọn huấn luyện viên và gợi ý phù hợp với bạn.'} /*END*/),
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
      subtitle: (isOpic ? '${tr('OPIc 등급 기준이에요.', 'Based on OPIc levels.', ja: 'OPIcの等級基準です。', zh: '以 OPIc 等级为准。', tw: '以 OPIc 等級為準。')} ' : '') +
          tr('지금 대충 골라도 괜찮아요. 나중에 언제든 바꿀 수 있어요.', 'A rough guess is fine — you can change it anytime.', ja: '今はざっくり選んで大丈夫です。あとでいつでも変更できます。', zh: '现在大概选一下就行，之后随时可以更改。', tw: '現在大概選一下就好，之後隨時都能更改。'),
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

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// 나에 대해: 상대에게 보일 이름 + 태어난 해와 달(기본값 없음).
class _AboutStep extends StatelessWidget {
  const _AboutStep({required this.name, required this.nameError, required this.year, required this.month, required this.onYear, required this.onMonth});
  final TextEditingController name;
  final String? nameError;
  final int? year, month;
  final ValueChanged<int?> onYear, onMonth;

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: tr('나를 소개해 주세요', 'Tell us about you', ja: 'あなたのことを教えてください', zh: '介绍一下你自己', tw: '介紹一下你自己'),
      subtitle: tr('언어 친구에게 보일 프로필이에요. 사진과 소개는 나중에 더할 수 있어요.',
          'This is the profile your language partners will see. You can add a photo and a bio later.',
          ja: '言語交換の相手に表示されるプロフィールです。写真や自己紹介はあとで追加できます。',
          zh: '这是语伴会看到的个人资料。照片和自我介绍可以之后再添加。',
          tw: '這是語伴會看到的個人檔案。照片和自我介紹可以之後再新增。'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(tr('이름(언어 친구에게 보이는 이름)', 'Name (what your partners will see)', ja: '名前（相手に表示されます）', zh: '名字（语伴会看到）', tw: '名字（語伴會看到）')),
          TextField(
            key: const ValueKey('onb_name'),
            controller: name,
            maxLength: 24,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: tr('예: 민수', 'e.g. Alex', ja: '例: ゆうき', zh: '例如：小明', tw: '例如：小明'),
              helperText: tr('2~24자', '2–24 characters', ja: '2〜24文字', zh: '2～24 个字符', tw: '2～24 個字元'),
              errorText: nameError,
              errorMaxLines: 2,
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
            ),
          ),
          const SizedBox(height: 10),
          _label(tr('태어난 해와 달', 'Birth year and month', ja: '生まれた年と月', zh: '出生年月', tw: '出生年月')),
          Row(children: [
            Expanded(
              child: _drop<int>(
                const ValueKey('onb_birth_year'),
                year,
                tr('해', 'Year', ja: '年', zh: '年', tw: '年'),
                [for (var y = DateTime.now().year - 13; y >= 1930; y--) (y, tr('$y년', '$y', ja: '$y年', zh: '$y年', tw: '$y年'), 'onb_year_$y')],
                onYear,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _drop<int>(
                const ValueKey('onb_birth_month'),
                month,
                tr('달', 'Month', ja: '月', zh: '月', tw: '月'),
                [for (var m = 1; m <= 12; m++) (m, tr('$m월', _monthsEn[m - 1], ja: '$m月', zh: '$m月', tw: '$m月'), 'onb_month_$m')],
                onMonth,
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
                tr('나이는 나이대로만 보이고, 언어 교환은 만 18세 이상만 할 수 있어요.',
                    'Others only see your age range, and language exchange is for ages 18 and up.',
                    ja: '年齢は年代でのみ表示され、言語交換は18歳以上の方のみご利用いただけます。',
                    zh: '他人只能看到你的年龄段，语言交换仅限年满 18 岁的用户使用。',
                    tw: '他人只會看到你的年齡層，語言交換僅限年滿 18 歲的使用者使用。'),
                style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.inkSoft)),
          ),
        ],
      ),
    );
  }

  static Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
      );

  static Widget _drop<T>(Key key, T? value, String hint, List<(T, String, String)> items, ValueChanged<T?> onChanged) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.line)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            key: key,
            value: value,
            isExpanded: true,
            hint: Text(hint),
            items: [for (final i in items) DropdownMenuItem(value: i.$1, child: Text(i.$2, key: ValueKey(i.$3)))],
            onChanged: onChanged,
          ),
        ),
      );
}

/// 관심사(0~8개) + 이용 규칙 동의(끝내려면 필요 — 서버가 agreed 를 요구한다).
class _InterestsStep extends StatelessWidget {
  const _InterestsStep({required this.tags, required this.agreed, required this.onTag, required this.onAgree});
  final Set<String> tags;
  final bool agreed;
  final ValueChanged<String> onTag;
  final ValueChanged<bool> onAgree;

  @override
  Widget build(BuildContext context) {
    return _StepShell(
      title: tr('무엇에 관심이 있나요?', 'What are you into?', ja: '何に興味がありますか？', zh: '你对什么感兴趣？', tw: '你對什麼感興趣？'),
      subtitle: tr('관심사가 같은 언어 친구를 찾기 쉬워져요. 8개까지 고를 수 있고, 하나 이상 고르는 걸 추천해요.',
          'Shared interests make it easier to find partners. Choose up to 8 — we recommend at least one.',
          ja: '同じ興味を持つ相手が見つけやすくなります。8個まで選べます。1つ以上選ぶのがおすすめです。',
          zh: '有共同兴趣更容易找到语伴。最多可选 8 个，建议至少选 1 个。',
          tw: '有共同興趣更容易找到語伴。最多可選 8 個，建議至少選 1 個。'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in PersonaTags.labels.keys)
              PillChip(
                key: ValueKey('onb_tag_$k'),
                label: PersonaTags.label(k),
                selected: tags.contains(k),
                dense: true,
                accent: AppColors.teal,
                onTap: () => onTag(k),
              ),
          ]),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(12)),
            child: Text(
              // 프로필 고치기 화면(profile_edit_screen.dart)의 이용 규칙과 같은 글.
              tr(
                '이용 규칙\n· 언어 교환을 위한 곳입니다. 데이트·만남 요구, 성적인 내용, 돈 요구, 광고는 금지입니다.\n'
                    '· 사람과의 대화는 신고 확인을 위해 서버에 마지막 메시지 후 30일 동안 보관됩니다(AI 대화는 폰에만 있습니다).\n'
                    '· 처음 3일은 전화번호·링크·메신저 아이디가 가려집니다.\n· 규칙을 어기면 경고·기간 정지·영구 정지됩니다.',
                'Rules\n· This is a place for language exchange. Asking for dates or meetups, sexual content, asking for money, and ads are not allowed.\n'
                    '· Chats with people are kept on our server for 30 days after the last message so reports can be reviewed (AI chats stay only on your phone).\n'
                    '· For the first 3 days, phone numbers, links, and messenger IDs are hidden.\n· Breaking the rules leads to a warning, a temporary suspension, or a permanent ban.',
                ja: '利用ルール\n· ここは言語交換のための場所です。デートや会うことの要求、性的な内容、金銭の要求、広告は禁止です。\n'
                    '· 人との会話は、通報内容の確認のため、最後のメッセージから30日間サーバーに保管されます（AIとの会話は端末にのみ保存されます）。\n'
                    '· 最初の3日間は、電話番号・リンク・メッセンジャーIDが伏せられます。\n· ルールに違反すると、警告・一時停止・永久停止となります。',
                zh: '使用规则\n· 这里是进行语言交换的地方。禁止要求约会或见面、色情内容、索要钱财和广告。\n'
                    '· 为核实举报，与真人的聊天记录会在最后一条消息后在服务器上保存 30 天（AI 聊天只保存在手机上）。\n'
                    '· 最初 3 天内，电话号码、链接和聊天软件账号会被隐藏。\n· 违反规则将受到警告、限期封禁或永久封禁。',
                tw: '使用規則\n· 這裡是進行語言交換的地方。禁止要求約會或見面、色情內容、索要金錢和廣告。\n'
                    '· 為查證檢舉，與真人的聊天紀錄會在最後一則訊息後於伺服器上保存 30 天（AI 聊天只保存在手機上）。\n'
                    '· 最初 3 天內，電話號碼、連結和通訊軟體帳號會被隱藏。\n· 違反規則將受到警告、限期停權或永久停權。',
              ),
              style: const TextStyle(fontSize: 12.5, height: 1.55, color: AppColors.inkSoft),
            ),
          ),
          CheckboxListTile(
            key: const ValueKey('onb_agree'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.teal,
            title: Text(
                tr('이용 규칙과 대화 보관에 동의합니다', 'I agree to the rules and to chats being stored',
                    ja: '利用ルールと会話の保管に同意します', zh: '我同意使用规则和聊天记录的保存', tw: '我同意使用規則和聊天紀錄的保存'),
                style: const TextStyle(fontSize: 14)),
            value: agreed,
            onChanged: (v) => onAgree(v == true),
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
