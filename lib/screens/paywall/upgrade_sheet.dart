import 'package:flutter/material.dart';

import '../../services/chatlish_api.dart';
import 'package:flutter/services.dart';

import '../../services/purchase_service.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/ui_kit.dart';

/// 업그레이드 시트 — Free / Pro 두 등급(2026-11-26). Pro = 월 \$5.99 · 연 \$44.99(월 \$3.75), 연간만 3일 무료 체험. 평생 이용권 없음.
///
/// [trigger]가 있으면 상단에 전환 트리거 문구를 보여준다 (매칭 한도 /
/// 고급 표현 잠금 / 약점 보고서 미리보기 — 메모 09의 Trigger 1·2·4).
/// 결제 = 스토어 구독(PurchaseService) → 서버 확인 뒤 Pro. 스토어에 상품이 없으면 '준비 중'(시험 빌드는 결제 없이 전환).
Future<void> showUpgradeSheet(BuildContext context, {String? trigger}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _UpgradeSheet(trigger: trigger),
  );
}

class _UpgradeSheet extends StatefulWidget {
  const _UpgradeSheet({this.trigger});
  final String? trigger;

  @override
  State<_UpgradeSheet> createState() => _UpgradeSheetState();
}

class _UpgradeSheetState extends State<_UpgradeSheet> {
  String? get trigger => widget.trigger;

  @override
  void initState() {
    super.initState();
    purchases.error = null;
    purchases.loadProducts();
    ChatlishApi.logEvent('paywall_open');
  }

  static const _features = <Tier, List<String>>{
    Tier.basic: ['광고 제거', '번역 무제한', '플래시카드 무제한'],
    Tier.pro: [
      'AI 추천 문장 B1·B2 전부 열기',
      '대화 리포트 무제한 · 약점 전체 공개',
      '무료 기능(대화·번역·음성 메시지·코치)은 그대로',
    ],
    Tier.master: [
      'Opus 기반 심층 분석',
      '원어민급 Level 4–5 용법 추천',
      '월간 학습 컨설팅 리포트',
      'AI 원어민 모의 역할극',
    ],
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([progress, purchases]),
      builder: (context, _) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (trigger != null) _triggerBanner(trigger!),
                  Text('chatlish+', style: AppType.serif(24)),
                  const SizedBox(height: 4),
                  Text('연간 \$44.99 — 월 \$3.75, 37% 할인 · 연간은 3일 무료 체험',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    for (final t in [Tier.pro])
                      _tierCard(context, t),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
              child: Text(
                  purchases.error ??
                      (purchases.canBuy
                          ? '구독은 스토어 계정으로 결제되고, 스토어 설정에서 언제든 해지할 수 있어요'
                          : PurchaseService.testUpgrade
                              ? '시험 빌드 — 스토어 상품이 없어 결제 없이 전환됩니다'
                              : '스토어 결제를 준비하고 있어요'),
                  style: AppType.micro.copyWith(
                      color: purchases.error != null ? AppColors.coralDeep : null)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _triggerBanner(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.coralSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_open_rounded, size: 17, color: AppColors.coralDeep),
          const SizedBox(width: 9),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: AppColors.coralDeep)),
          ),
        ],
      ),
    );
  }

  Widget _tierCard(BuildContext context, Tier t) {
    final current = progress.tier == t;
    final highlight = t == Tier.pro; // 메인 상품 (메모 09)
    final accent = switch (t) {
      Tier.basic => AppColors.teal,
      Tier.pro => AppColors.coral,
      _ => AppColors.purple,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlight ? accent : AppColors.line,
          width: highlight ? 1.6 : 1,
        ),
        boxShadow: highlight ? AppColors.softShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(t.label, style: AppType.serif(18)),
              const SizedBox(width: 8),
              if (highlight) Tag(text: '추천', color: accent, filled: true),
              const Spacer(),
              Text(purchases.price(PurchaseService.monthly) ?? t.price,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: accent)),
              Text(' /월',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkFaint)),
            ],
          ),
          if (t == Tier.pro)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                    purchases.price(PurchaseService.yearly) != null
                        ? '또는 연 ${purchases.price(PurchaseService.yearly)}'
                        : '또는 연 \$44.99 (월 \$3.75)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
              ),
            ),
          const SizedBox(height: 10),
          for (final f in _features[t]!)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Icon(Icons.check_rounded, size: 14, color: accent),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(f,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.inkSoft)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: current
                ? Container(
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: const Text('사용 중',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.inkFaint)),
                  )
                : _buyButtons(context, t),
          ),
        ],
      ),
    );
  }

  void _done(BuildContext context, Tier t) {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      duration: const Duration(milliseconds: 1600),
      content: Text('${t.label} 시작! 잠금이 해제됐어요 ✨'),
    ));
  }

  Widget _buyButtons(BuildContext context, Tier t) {
    if (!purchases.loaded) {
      return const SizedBox(
          height: 42, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))));
    }
    if (!purchases.canBuy) {
      if (!PurchaseService.testUpgrade) {
        // 스토어 상품이 아직 없는 시험 기간: 결제 대신 "관심 있어요"만 받는다(서버가 횟수를 센다).
        return GradientButton(
          label: '출시되면 쓰고 싶어요',
          height: 42,
          gradient: AppColors.brandSunset,
          onTap: () {
            HapticFeedback.mediumImpact();
            ChatlishApi.logEvent('paywall_want');
            Navigator.of(context).maybePop();
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                behavior: SnackBarBehavior.floating, content: Text('고마워요! 아직 결제는 열리지 않았어요. 관심을 기록해 둘게요.')));
          },
        );
      }
      return GradientButton(
        label: '${t.label} 시작하기 (시험)',
        height: 42,
        gradient: AppColors.brandSunset,
        onTap: () {
          HapticFeedback.mediumImpact();
          progress.upgrade(t);
          _done(context, t);
        },
      );
    }
    final yearly = purchases.products[PurchaseService.yearly];
    final monthly = purchases.products[PurchaseService.monthly];
    return Opacity(
      opacity: purchases.busy ? 0.5 : 1,
      child: IgnorePointer(
        ignoring: purchases.busy,
        child: Column(
          children: [
            if (yearly != null)
              GradientButton(
                label: purchases.hasTrial(PurchaseService.yearly)
                    ? '연간 · 3일 무료로 시작'
                    : '연간 ${purchases.price(PurchaseService.yearly)}',
                height: 42,
                gradient: AppColors.brandSunset,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  purchases.buy(PurchaseService.yearly);
                },
              ),
            if (monthly != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SizedBox(
                  width: double.infinity,
                  height: 42,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.coralDeep,
                      side: const BorderSide(color: AppColors.coral),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21)),
                    ),
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      purchases.buy(PurchaseService.monthly);
                    },
                    child: Text('월간 ${purchases.price(PurchaseService.monthly)}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            TextButton(
              onPressed: purchases.restore,
              child: const Text('구매 복원',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkFaint)),
            ),
          ],
        ),
      ),
    );
  }
}
