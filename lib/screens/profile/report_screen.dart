import 'package:flutter/material.dart';

import '../../data/nuance_data.dart';
import '../../models/models.dart';
import '../../services/pron_service.dart';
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
///   나머지 3개는 Pro 잠금 = 메모 09의 전환 트리거 2 그대로.
/// - 문화 함의 카드: 표면 뜻 ≠ 진짜 의미 (메모 10-G)
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key});

  /// 페어별 학습 함정 (메모 10-K) — 타겟 언어 기준 약점 5가지 시드.
  static const _weaknesses = <String, List<(String, String, int)>>{
    'en': [
      ('관사 a/the', '한국어에 없는 개념이라 거의 모든 문장에서 빠져요', 82),
      ('시제 조합', 'have been -ing 같은 완료+진행 결합을 피하는 패턴이 보여요', 74),
      ('전치사 in/on/at', '시간·장소 전치사를 서로 바꿔 쓰는 실수가 잦아요', 68),
      ('구동사 회피', 'put up with 대신 딱딱한 단어(tolerate)만 골라요', 61),
      ('어휘 레지스터', '격식/일상 어휘 구분이 흐려요 — 친구챗에 문어체가 섞여요', 55),
    ],
    'ko': [
      ('은/는 vs 이/가', '주제와 주어의 구분 — 모든 문장에 나오는 1순위 함정', 85),
      ('어순 SOV', '동사를 문장 끝에 두는 습관이 아직 안 잡혔어요', 76),
      ('경어 단계', '해요체와 합쇼체가 한 대화 안에서 섞여요', 70),
      ('받침 발음', 'ㄱ/ㅂ/ㄷ 받침과 연음 규칙이 약해요', 62),
      ('한자어/고유어', '격식 맥락에서 고유어를, 일상에서 한자어를 골라요', 54),
    ],
    'ja': [
      ('조사 は/が', '주제·주어 구분이 은/는 vs 이/가와 같은 급의 함정이에요', 80),
      ('경어(겸양/존경)', '謙譲語와 尊敬語의 방향이 자주 뒤집혀요', 73),
      ('한자 음독/훈독', '음독·훈독 선택이 불안정해요', 67),
      ('수수표현', 'あげる/くれる/もらう의 방향 감각이 약해요', 60),
      ('ている', '~고 있다와 1:1이 아닌 상태 용법을 놓쳐요', 53),
    ],
    'zh': [
      ('성조', '2성과 3성의 구분이 특히 약해요', 84),
      ('어순 전환', 'SOV 습관이 남아 목적어가 동사 뒤로 늦게 와요', 72),
      ('분류사', '个에 몰아 쓰는 패턴 — 张/条/件 구분이 필요해요', 66),
      ('了의 용법', '완료와 변화의 了를 혼용해요', 59),
      ('한자어 간극', '같은 한자인데 한국어와 뜻이 다른 단어에서 실수해요', 52),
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
        title: const Text('학습 리포트'),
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
            _sectionHeader('대화 리포트'),
            ConversationReportSection(lang: target),
            if (pron.forLang(target).isNotEmpty) ...[
              const SizedBox(height: 24),
              _sectionHeader('발음 연습'),
              _pronCard(context, target),
            ],
            const SizedBox(height: 24),
            _scoreHero(context),
            const SizedBox(height: 24),
            if (reportService.saved(target)?.hasAxes != true) ...[
              _sectionHeader('3축 평가 (예시)'),
              _gucCard(context),
              const SizedBox(height: 24),
            ],
            _sectionHeader('표현 축 커버리지'),
            Text('사다리에서 실제로 올라본 델타 축 — 실사용 기록으로 채워져요',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            _deltaCoverage(context),
            const SizedBox(height: 24),
            if (reportService.saved(target) == null) ...[
              _sectionHeader('자주 나오는 약점 (예시)'),
              Text(
                '${Language.byCode(target).native} 학습자에게 흔한 함정이에요 — 위에서 리포트를 만들면 내 대화에서 찾은 약점으로 바뀌어요',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < weak.length; i++) _weaknessCard(context, i, weak[i]),
              const SizedBox(height: 24),
            ],
            if (nuances.isNotEmpty) ...[
              _sectionHeader('진짜 의미 카드'),
              Text('표면 뜻과 진짜 의미가 다른 표현 — 이번 주 복습 추천',
                  style: Theme.of(context).textTheme.bodySmall),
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
          Text('발음이 잘 안 들렸던 문장이에요. ▶ 로 듣고 따라 말해 보세요.', style: Theme.of(context).textTheme.bodySmall),
          for (final it in list)
            Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.text,
                            style: const TextStyle(fontSize: 14.5, height: 1.35, fontWeight: FontWeight.w600, color: AppColors.ink)),
                        if (it.heard.isNotEmpty && it.heard != it.text)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text('들린 말: ${it.heard} · 발음 ${it.score}/5', style: AppType.micro),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text('발음 ${it.score}/5', style: AppType.micro),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '듣기',
                  icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.teal, size: 30),
                  onPressed: () async {
                    final ok = await pron.speak(it.text, it.lang);
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          behavior: SnackBarBehavior.floating, content: Text('이 언어의 음성이 폰에 없어요 — 폰 설정의 음성 출력에서 받을 수 있어요')));
                    }
                  },
                ),
                IconButton(
                  tooltip: '지우기',
                  icon: const Icon(Icons.close_rounded, color: AppColors.inkFaint, size: 18),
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
              _heroStat('학습 점수', '${progress.learnPoints}'),
              _heroDivider(),
              _heroStat('실전 점수', '${progress.usePoints}'),
              _heroDivider(),
              _heroStat('연속 학습', '${progress.streakDays}일'),
            ],
          ),
          const SizedBox(height: 16),
          Text('레벨별 사다리 사용',
              style: AppType.micro.copyWith(color: Colors.white70)),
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
          Text(value,
              style: AppType.serif(22, color: Colors.white)),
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
    final max = progress.usedByLevel.values
        .fold<int>(1, (m, v) => v > m ? v : m);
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
                    widthFactor:
                        ((progress.usedByLevel[l] ?? 0) / max).clamp(0.04, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient:
                            const LinearGradient(colors: AppColors.learnGradient),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text('$l · ${progress.usedByLevel[l] ?? 0}',
                    style: AppType.micro
                        .copyWith(color: Colors.white54, fontSize: 9.5)),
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
      ('자연스러움', 'Naturalness — 원어민이 실제 쓰는 표현인가', 58 + boost, AppColors.teal),
      ('활용도', 'Utility — 자주, 여러 맥락에서 쓸 수 있는가', 71 + boost ~/ 2, AppColors.indigo),
      ('학습 가치', 'Learning value — 다음 단계로 이어지는가', 64 + boost, AppColors.coral),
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
                      Text(label,
                          style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                      const Spacer(),
                      Text('$score',
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: color)),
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
                _deltaChip(e.value, progress.deltaUsed[e.key] ?? 0),
            ],
          ),
          if (unused.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.flag_outlined, size: 14, color: AppColors.coral),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '다음 목표: ${unused.take(3).map((k) => deltaLabelKo[k]).join(' · ')} 축의 표현을 사다리에서 올라보세요',
                    style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.coralDeep),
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
            color: used ? AppColors.tealDeep : AppColors.inkFaint),
      ),
    );
  }

  // ---- 약점 카드 (2 공개 + 3 잠금 = Trigger 2) ------------------------------

  Widget _weaknessCard(
      BuildContext context, int index, (String, String, int) w) {
    final locked = index >= 2 && !progress.tier.atLeast(Tier.pro);
    final (title, detail, severity) = w;
    return GestureDetector(
      onTap: locked
          ? () => showUpgradeSheet(context,
              trigger: '약점 3가지가 더 발견됐어요 — Pro에서 전체 분석과 보강 경로를 확인하세요')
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
                  ? const Icon(Icons.lock_rounded,
                      size: 16, color: AppColors.inkFaint)
                  : Text('${index + 1}',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: severity >= 75
                              ? AppColors.danger
                              : severity >= 60
                                  ? AppColors.warn
                                  : AppColors.teal)),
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
                        const Text('Pro에서 확인',
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.purple)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(title,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink)),
                            ),
                            Text('빈도 $severity%',
                                style: AppType.micro),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(detail,
                            style: const TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                color: AppColors.inkSoft)),
                      ],
                    ),
            ),
            if (locked)
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.inkFaint, size: 20),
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
                child: Text('"${n.phrase}"',
                    style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: n.riskColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(n.riskLabel,
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: n.riskColor)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _nuanceLine('사전 뜻', n.literal, AppColors.inkFaint),
          const SizedBox(height: 4),
          _nuanceLine('진짜 의미', n.implied, AppColors.tealDeep),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.tips_and_updates_outlined,
                  size: 13, color: n.riskColor),
              const SizedBox(width: 5),
              Expanded(
                child: Text(n.tip,
                    style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: n.riskColor)),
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
        SizedBox(
          width: 56,
          child: Text(label, style: AppType.micro),
        ),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: color)),
        ),
      ],
    );
  }
}


/// 내 대화에서 뽑은 실제 리포트(2026-11-26): 만들기 버튼 → 서버 분석(1~3분) → 요약·점수·교정·약점·잘한 점·다음 연습.
/// 약점은 2개까지 공개, 나머지는 Pro(메모 09 Trigger 2 그대로). 교정은 전부 공개.
class ConversationReportSection extends StatefulWidget {
  const ConversationReportSection({super.key, required this.lang});
  final String lang;

  @override
  State<ConversationReportSection> createState() => _ConversationReportSectionState();
}

class _ConversationReportSectionState extends State<ConversationReportSection> {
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
        final r = reportService.saved(widget.lang);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _makeCard(context, r),
            if (r != null) ...[
              const SizedBox(height: 12),
              _summaryCard(context, r),
              if (r.corrections.isNotEmpty) ...[
                const SizedBox(height: 16),
                _label('이렇게 말하면 더 좋아요'),
                for (final c in r.corrections) _correction(c),
              ],
              if (r.weaknesses.isNotEmpty) ...[
                const SizedBox(height: 16),
                _label('내 대화에서 찾은 약점'),
                for (var i = 0; i < r.weaknesses.length; i++) _weakness(context, i, r.weaknesses[i]),
              ],
              if (r.wanted.isNotEmpty) ...[
                const SizedBox(height: 16),
                _label('말하고 싶었던 표현 (음성으로 한 말)'),
                for (final w in r.wanted) _wanted(w),
              ],
              if (r.next.isNotEmpty) ...[
                const SizedBox(height: 16),
                _label('다음에 연습할 것'),
                _bullets(r.next, Icons.flag_outlined, AppColors.coral),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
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
    if (s.running) {
      sub = '대화를 분석하는 중… ${s.elapsed}초 (보통 1~3분. 앱을 나갔다 와도 이어서 받아요)';
    } else if (s.error != null) {
      sub = s.error!;
    } else {
      // 리포트 한 장 = 직접 쓴 문장 10개, 오래된 것부터. 대기 문장이 10개가 안 되면 몇 개 더 필요한지 알려 준다.
      const n = ReportService.batch;
      final wait = mine >= n
          ? '새 문장 $mine개 대기 — 오래된 $n개로 다음 리포트를 만들어요'
          : '새 문장 $mine개 · ${n - mine}개 더 쓰면 다음 리포트를 만들 수 있어요';
      if (r != null && s.needsUpgrade(widget.lang)) {
        sub = '오늘 무료 1개를 만들었어요 — 더 만들려면 Pro\n$wait';
      } else if (r != null) {
        sub = '${r.at.month}월 ${r.at.day}일 ${r.at.hour.toString().padLeft(2, '0')}:${r.at.minute.toString().padLeft(2, '0')} · 문장 ${r.turns}개 분석\n$wait';
      } else {
        sub = '리포트 한 장은 내가 직접 쓴 문장 $n개로 만들어요\n$wait';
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
                Text(r == null ? '내 대화로 리포트 만들기' : '내 대화 리포트',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(sub,
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: s.error != null && !s.running ? AppColors.coralDeep : AppColors.inkSoft)),
                if (s.running) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: const LinearProgressIndicator(minHeight: 4, backgroundColor: AppColors.surfaceAlt),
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
                      showUpgradeSheet(context, trigger: '대화 리포트는 하루 1개가 무료예요 — 더 만들려면 Pro');
                    } else {
                      reportService.generate(widget.lang);
                    }
                  }
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(r == null ? '만들기' : '다음 리포트',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(BuildContext context, ConversationReport r) {
    const axes = [
      ('naturalness', '자연스러움', '원어민이 실제 쓰는 표현인가', AppColors.teal),
      ('utility', '활용도', '자주, 여러 상황에서 쓸 수 있는 표현인가', AppColors.indigo),
      ('learning', '학습 가치', '쉬운 형태를 넘어 다음 단계로 가고 있는가', AppColors.coral),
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
                decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(8)),
                child: Text('대화로 본 수준 ${r.level}',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
              ),
            ),
          Text(r.summary, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.ink)),
          if (r.hasAxes) ...[
            const SizedBox(height: 14),
            const Text('3축 평가', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
            for (final (k, label, sub, color) in axes)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(label,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        const SizedBox(width: 6),
                        Expanded(
                            child: Text(sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint))),
                        Text('${r.axisScore(k)}',
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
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
                      Text(r.axisNote(k),
                          style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkSoft)),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 10),
            const Text('점수는 AI 가 이 대화만 보고 매긴 참고값이에요',
                style: TextStyle(fontSize: 10.5, color: AppColors.inkFaint)),
          ] else ...[
            const SizedBox(height: 8),
            const Text('3축 평가는 "다시 만들기"를 누르면 나와요',
                style: TextStyle(fontSize: 11, color: AppColors.inkFaint)),
          ],
        ],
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
          Text('${c['original'] ?? ''}',
              style: const TextStyle(
                  fontSize: 13, height: 1.4, color: AppColors.inkFaint, decoration: TextDecoration.lineThrough)),
          const SizedBox(height: 5),
          Text('${c['better'] ?? ''}',
              style: const TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
          if ('${c['why'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('${c['why']}', style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkSoft)),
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
                    child: Icon(Icons.mic_none_rounded, size: 14, color: AppColors.inkFaint)),
                const SizedBox(width: 5),
                Expanded(
                    child: Text('${w['native']}',
                        style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.inkSoft))),
              ],
            ),
          const SizedBox(height: 5),
          Text('${w['target'] ?? ''}',
              style: const TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
          if ('${w['tip'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('${w['tip']}', style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkSoft)),
          ],
        ],
      ),
    );
  }

  Widget _weakness(BuildContext context, int i, Map<String, dynamic> w) {
    final locked = i >= 2 && !progress.tier.atLeast(Tier.pro);
    return GestureDetector(
      onTap: locked
          ? () => showUpgradeSheet(context, trigger: '약점이 더 발견됐어요 — Pro에서 전체 분석을 확인하세요')
          : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: _box,
        child: locked
            ? const Row(
                children: [
                  Icon(Icons.lock_rounded, size: 16, color: AppColors.inkFaint),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text('Pro에서 확인',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.purple))),
                  Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}. ${w['title'] ?? ''}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text('${w['detail'] ?? ''}', style: const TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.inkSoft)),
                  if ('${w['example'] ?? ''}'.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('${w['example']}',
                        style: const TextStyle(fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w600, color: AppColors.tealDeep)),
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
                  Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 15, color: color)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(t, style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.ink))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
