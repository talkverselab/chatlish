import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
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
  static const _steps = 5;

  void _next() {
    if (_step == _steps - 1) {
      appState.completeOnboarding(); // 다음 실행부터 메인 셸 직행
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 480),
          pageBuilder: (_, __, ___) => const MainShell(initialIndex: 1, openPersonaChat: true),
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
                  children: const [
                    _LanguageStep(isNative: true),
                    _LanguageStep(isNative: false),
                    _GoalsStep(),
                    _LevelStep(),
                    _PersonaStep(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: AnimatedBuilder(
                animation: appState,
                builder: (context, _) => GradientButton(
                  label: _step == _steps - 1 ? '시작하기' : '계속',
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

class _LanguageStep extends StatelessWidget {
  const _LanguageStep({required this.isNative});
  final bool isNative;

  @override
  Widget build(BuildContext context) {
    final selected = isNative ? appState.nativeLang : appState.targetLang;
    return _StepShell(
      title: isNative ? '모국어가 무엇인가요?' : '어떤 언어를 배우고 싶나요?',
      subtitle: isNative
          ? 'UI와 번역이 이 언어로 맞춰져요.'
          : '채팅방마다 학습 언어를 명시해요. 이 언어로 입력한 발화만 평가·기록돼요.',
      child: Column(
        children: [
          for (final l in Language.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LangRow(
                lang: l,
                selected: selected == l.code,
                onTap: () =>
                    isNative ? appState.setNative(l.code) : appState.setTarget(l.code),
              ),
            ),
        ],
      ),
    );
  }
}

class _LangRow extends StatelessWidget {
  const _LangRow({required this.lang, required this.selected, required this.onTap});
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
              child: const Icon(Icons.check_circle_rounded,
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
      title: '무엇을 위해 배우나요?',
      subtitle: '${lang.native} 학습에 맞는 시험·목적이에요. 1~3개 선택하면 코치와 추천이 맞춰져요.',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final g in Mock.goalsFor(appState.targetLang))
            PillChip(
              label: g.$1,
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
    );
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep();

  @override
  Widget build(BuildContext context) {
    final isOpic = appState.goals.contains('OPIc');
    final levels = isOpic
        ? const [
            ('A1', '입문 · NL~NH', '기초 단어와 짧은 표현 위주'),
            ('A2', '초급 · IL~IM2', '익숙한 일상 주제를 문장으로 답해요'),
            ('B1', '중급 · IM3~IH', '문단 단위로 서사·묘사가 가능해요'),
            ('B2', '고급 · IH~AL', '복잡한 상황도 유창하게 — OPIc 최고 등급대'),
          ]
        : const [
            ('A1', '입문', '단어와 짧은 문장 위주'),
            ('A2', '초급', '익숙한 주제로 간단히'),
            ('B1', '중급', '일상 대화가 가능해요'),
            ('B2', 'B2 이상', '복잡한 주제도 이해하고 원어민과 자연스럽고 유창하게 소통'),
          ];
    return _StepShell(
      title: '현재 실력은 어느 정도인가요?',
      subtitle: isOpic
          ? 'OPIc 등급 기준이에요. 지금 대충 골라도 30초 진단으로 자동 보정돼요.'
          : '지금 대충 골라도 30초 진단으로 자동 보정돼요.',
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

class _PersonaStep extends StatelessWidget {
  const _PersonaStep();

  @override
  Widget build(BuildContext context) {
    // 시험 목표가 있으면 코치를 맨 위로, 아니면 학습언어 친구를 맨 위로.
    final hasExam = appState.goals
        .intersection({'TOEIC', 'TOEFL', 'OPIc', 'OPI'}).isNotEmpty;
    final ordered = [...Mock.personas]..sort((a, b) {
        int rank(Persona p) {
          if (p.id == 'coach') return hasExam ? 0 : 9;
          return p.targetLang == appState.targetLang ? 1 : 5;
        }
        return rank(a).compareTo(rank(b));
      });
    return _StepShell(
      title: '첫 대화 연습 상대를 골라보세요',
      subtitle: '코치는 시험을 출제·코칭하고, 친구들은 자기 언어로 일상 수다를 떨어요.',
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
                            Text(p.tone, style: Theme.of(context).textTheme.bodySmall),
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
