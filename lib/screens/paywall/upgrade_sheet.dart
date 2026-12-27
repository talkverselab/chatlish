import '../people/exchange_strings.dart';
import '../../services/account_service.dart';
import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../services/chatlish_api.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/purchase_service.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/ui_kit.dart';

/// 업그레이드 시트 — Free / chatlish+ 두 등급(2026-11-26). chatlish+ = 월 \$5.99 · 연 \$44.99(월 \$3.75), 연간만 3일 무료 체험. 평생 이용권 없음.
///
/// [trigger]가 있으면 상단에 전환 트리거 문구를 보여준다 (매칭 한도 /
/// 고급 표현 잠금 / 약점 보고서 미리보기 — 메모 09의 Trigger 1·2·4).
/// 결제 = 스토어 구독(PurchaseService) → 서버 확인 뒤 chatlish+. 스토어에 상품이 없으면 '준비 중'(시험 빌드는 결제 없이 전환).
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

  static Map<Tier, List<String>> get _features => <Tier, List<String>>{
        Tier.basic: [
          tr('광고 제거', 'No ads',
              ja: '広告なし',
              zh: '无广告',
              tw: '無廣告'),
          tr('번역 무제한', 'Unlimited translation',
              ja: '翻訳し放題',
              zh: '翻译无限次',
              tw: '翻譯無限次'),
          tr('플래시카드 무제한', 'Unlimited flashcards',
              ja: 'フラッシュカード使い放題',
              zh: '闪卡无限用',
              tw: '單字卡無限用'),
        ],
        // 2026-12-27 구성(사용자 결정 — 듀엣 비교표): 대화를 만드는 행동은 무료, chatlish+ 는 더 잘 찾고 더 깊이 배우는 도구.
        Tier.pro: [
          tr('하루 30명에게 새로 인사 (무료 10명)', 'Say hello to 30 new people a day (free: 10)',
              ja: '1日30人に新しくあいさつ（無料は10人）', zh: '每天向 30 位新朋友打招呼（免费 10 位）', tw: '每天向 30 位新朋友打招呼（免費 10 位）'),
          tr('고급 필터 — 도시, 나이대, 원어민만, 지금 활동 중', 'Advanced filters — city, age range, native speakers only, active now',
              ja: '詳細フィルター — 都市、年代、ネイティブのみ、今アクティブ', zh: '高级筛选 — 城市、年龄段、仅母语者、当前在线', tw: '進階篩選 — 城市、年齡層、僅母語者、目前上線'),
          tr('AI 추천 문장 B2 열기', 'Unlock AI suggested sentences at B2',
              ja: 'AIおすすめ文のB2を解放', zh: '解锁 B2 AI推荐句子', tw: '解鎖 B2 AI 推薦句子'),
          tr('대화 리포트 무제한 · 약점 전체 공개', 'Unlimited conversation reports · every weak point shown',
              ja: '会話レポート無制限 · 弱点をすべて表示', zh: '对话报告无限次 · 显示全部弱点', tw: '對話報告無限次 · 顯示全部弱點'),
          tr('외국어 일기 교정 하루 10편 (무료 1편)', 'Diary corrections: 10 a day (free: 1)',
              ja: '外国語日記の添削 1日10本（無料は1本）', zh: '外语日记批改每天 10 篇（免费 1 篇）', tw: '外語日記批改每天 10 篇（免費 1 篇）'),
        ],
        Tier.master: [
          tr('Opus 기반 심층 분석', 'Opus-powered deep analysis',
              ja: 'Opusによる詳細分析',
              zh: '基于 Opus 的深度分析',
              tw: '以 Opus 進行深度分析'),
          tr('원어민급 Level 4–5 용법 추천', 'Native-level usage tips (Level 4–5)',
              ja: 'ネイティブ級の用法アドバイス（Level 4–5）',
              zh: '母语者级用法推荐（Level 4–5）',
              tw: '母語者等級用法推薦（Level 4–5）'),
          tr('월간 학습 컨설팅 리포트', 'Monthly learning consultation report',
              ja: '月間学習コンサルティングレポート',
              zh: '每月学习咨询报告',
              tw: '每月學習諮詢報告'),
          tr('AI 원어민 모의 역할극', 'Role-play with an AI native speaker',
              ja: 'AIネイティブとのロールプレイ',
              zh: '与 AI 母语者角色扮演',
              tw: '與 AI 母語者角色扮演'),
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
                  if (account.founder && account.proUntil != null) _triggerBanner('${EX.founderTitle} — ${EX.founderUntil('${account.proUntil!.year}-${account.proUntil!.month.toString().padLeft(2, '0')}-${account.proUntil!.day.toString().padLeft(2, '0')}')}'),
                  Text('chatlish+', style: AppType.serif(24)),
                  const SizedBox(height: 4),
                  // 가격은 스토어가 준 그 나라 값으로만 적는다(2026-12-13 — 달러 고정 문구가 버튼의 현지 통화와 어긋났다). 못 받았으면 적지 않는다.
                  if (purchases.price(PurchaseService.yearly) != null && purchases.price(PurchaseService.monthly) != null)
                    Text(
                        '${tr('연간 {y} · 월간 {m}', 'Yearly {y} · Monthly {m}', ja: '年額 {y} · 月額 {m}', zh: '年付 {y} · 月付 {m}', tw: '年繳 {y} · 月繳 {m}').replaceAll('{y}', purchases.price(PurchaseService.yearly)!).replaceAll('{m}', purchases.price(PurchaseService.monthly)!)}\n${tr('처음 구독하면 연간은 7일 무료 체험', '7-day free trial on yearly for new subscribers', ja: '初めての購読なら年額プランは7日間無料体験', zh: '首次订阅年付方案可免费试用 7 天', tw: '首次訂閱年繳方案可免費試用 7 天')}',
                        style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            // 무료로 되는 범위를 먼저 적는다 — '무제한'·'B2 열기'의 기준이 보이게(2026-12-13).
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
              child: Align(alignment: AlignmentDirectional.centerStart, child: Text(account.peopleEnabled ? EX.exchangeFree : tr('무료: 추천 문장 A2·B1, 대화 리포트 하루 1장', 'Free: A2 and B1 suggested replies, one conversation report a day', ja: '無料：おすすめ文 A2·B1、会話レポート 1日1枚', zh: '免费：推荐句 A2·B1，对话报告每天1份', tw: '免費：推薦句 A2·B1，對話報告每天1份'), style: AppType.micro)),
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
                          ? tr('구독은 해지하지 않으면 같은 기간·가격으로 자동 갱신돼요. 갱신 24시간 전까지 스토어 설정에서 해지할 수 있어요.', 'Subscriptions renew automatically at the same price and period unless cancelled. Cancel at least 24 hours before renewal in your store settings.', ja: '購読は解約しない限り、同じ期間・価格で自動更新されます。更新の24時間前までにストアの設定から解約できます。', zh: '订阅如未取消，将按相同周期和价格自动续订。请在续订前至少 24 小时于商店设置中取消。', tw: '訂閱若未取消，將以相同期間與價格自動續訂。請在續訂前至少 24 小時於商店設定中取消。')
                          : PurchaseService.testUpgrade
                              ? tr('시험 빌드 — 스토어 상품이 없어 결제 없이 전환됩니다',
                                  'Test build — no store products yet, so you switch without paying',
                                      ja: 'テストビルド — ストアの商品がないため、支払いなしで切り替わります',
                                      zh: '测试版 — 商店暂无商品，无需付款即可切换',
                                      tw: '測試版 — 商店尚無商品，不必付款即可切換')
                              : tr('스토어 결제를 준비하고 있어요', 'Store billing is coming soon',
                                  ja: 'ストア決済は準備中です',
                                  zh: '商店支付即将开放',
                                  tw: '商店付款即將開放')),
                  style: AppType.micro.copyWith(
                      color: purchases.error != null ? AppColors.coralDeep : null)),
            ),
            // 구독 화면에는 이용약관·개인정보처리방침 링크가 있어야 한다(App Store 3.1.2).
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
              // 글이 긴 언어(몽골어 등)에서 한 줄에 안 들어가면 다음 줄로 넘긴다.
              child: Wrap(
                spacing: 16,
                children: [
                  _legalLink(tr('이용약관', 'Terms of Use', ja: '利用規約', zh: '使用条款', tw: '使用條款'), 'terms'),
                  _legalLink(tr('개인정보처리방침', 'Privacy Policy', ja: 'プライバシーポリシー', zh: '隐私政策', tw: '隱私權政策'), 'privacy'),
                  // 상품을 못 받아 구매 단추가 없을 때도 구매 복원은 보인다.
                  if (!purchases.canBuy && !PurchaseService.testUpgrade) ...[
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: purchases.restore,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(tr('구매 복원', 'Restore purchases', ja: '購入を復元', zh: '恢复购买', tw: '恢復購買'),
                            style: AppType.micro.copyWith(decoration: TextDecoration.underline, color: AppColors.inkSoft)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legalLink(String label, String page) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => launchUrl(Uri.parse('https://talkverse.uk/chatlish/$page/'), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(label,
            style: AppType.micro.copyWith(decoration: TextDecoration.underline, color: AppColors.inkSoft)),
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
              if (highlight) Tag(text: tr('추천', 'Recommended', ja: 'おすすめ', zh: '推荐', tw: '推薦'), color: accent, filled: true),
              const Spacer(),
              Text(purchases.price(PurchaseService.monthly) ?? t.price,
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w800, color: accent)),
              Text(tr(' /월', ' /mo', ja: ' /月', zh: ' /月', tw: ' /月'),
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
                        ? tr('또는 연 ${purchases.price(PurchaseService.yearly)}',
                            'or ${purchases.price(PurchaseService.yearly)} a year',
                                ja: '年額 ${purchases.price(PurchaseService.yearly)} も選べます',
                                zh: '或年付 ${purchases.price(PurchaseService.yearly)}',
                                tw: '或年繳 ${purchases.price(PurchaseService.yearly)}', /*L10N*/ x: {'ar': 'أو ${purchases.price(PurchaseService.yearly)} سنويًا', 'de': 'oder ${purchases.price(PurchaseService.yearly)} pro Jahr', 'el': 'ή ${purchases.price(PurchaseService.yearly)} τον χρόνο', 'es': 'o ${purchases.price(PurchaseService.yearly)} al año', 'fa': 'یا ${purchases.price(PurchaseService.yearly)} در سال', 'fil': 'o ${purchases.price(PurchaseService.yearly)} kada taon', 'fr': 'ou ${purchases.price(PurchaseService.yearly)} par an', 'hi': 'या ${purchases.price(PurchaseService.yearly)} सालाना', 'hu': 'vagy ${purchases.price(PurchaseService.yearly)} évente', 'id': 'atau ${purchases.price(PurchaseService.yearly)} per tahun', 'it': 'oppure ${purchases.price(PurchaseService.yearly)} all\'anno', 'kk': 'немесе жылына ${purchases.price(PurchaseService.yearly)}', 'km': 'ឬ ${purchases.price(PurchaseService.yearly)} ក្នុងមួយឆ្នាំ', 'lo': 'ຫຼື ${purchases.price(PurchaseService.yearly)} ຕໍ່ປີ', 'mn': 'эсвэл жилд ${purchases.price(PurchaseService.yearly)}', 'ms': 'atau ${purchases.price(PurchaseService.yearly)} setahun', 'my': 'သို့မဟုတ် တစ်နှစ် ${purchases.price(PurchaseService.yearly)}', 'nl': 'of ${purchases.price(PurchaseService.yearly)} per jaar', 'pl': 'lub ${purchases.price(PurchaseService.yearly)} rocznie', 'pt': 'ou ${purchases.price(PurchaseService.yearly)} por ano', 'ru': 'или ${purchases.price(PurchaseService.yearly)} в год', 'th': 'หรือ ${purchases.price(PurchaseService.yearly)} ต่อปี', 'tr': 'veya yıllık ${purchases.price(PurchaseService.yearly)}', 'uz': 'yoki yiliga ${purchases.price(PurchaseService.yearly)}', 'vi': 'hoặc ${purchases.price(PurchaseService.yearly)} mỗi năm'} /*END*/)
                        : '',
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
                    child: Text(tr('사용 중', 'Current plan',
                        ja: '利用中',
                        zh: '当前方案',
                        tw: '目前方案'),
                        style: const TextStyle(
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
      content: Text(tr('${t.label} 시작! 잠금이 해제됐어요 ✨', '${t.label} is on. Everything is unlocked ✨',
          ja: '${t.label}スタート！ロックが解除されました ✨',
          zh: '${t.label} 已开启！已全部解锁 ✨',
          tw: '${t.label} 已開啟！已全部解鎖 ✨', /*L10N*/ x: {'ar': '${t.label} مفعّل. كل شيء متاح لك ✨', 'de': '${t.label} ist aktiv. Alles ist freigeschaltet ✨', 'el': 'Το ${t.label} ενεργοποιήθηκε. Όλα ξεκλειδώθηκαν ✨', 'es': '${t.label} está activo. Todo está desbloqueado ✨', 'fa': '${t.label} فعال است. همه‌چیز باز شده ✨', 'fil': 'Naka-on na ang ${t.label}. Naka-unlock na ang lahat ✨', 'fr': '${t.label} est actif. Tout est débloqué ✨', 'hi': '${t.label} चालू है। सब कुछ अनलॉक है ✨', 'hu': '${t.label} bekapcsolva. Minden fel van oldva ✨', 'id': '${t.label} aktif. Semuanya sudah terbuka ✨', 'it': '${t.label} è attivo. Tutto sbloccato ✨', 'kk': '${t.label} қосылды. Бәрі ашық ✨', 'km': '${t.label} បានបើកហើយ។ អ្វីៗទាំងអស់ត្រូវបានដោះសោ ✨', 'lo': 'ເປີດໃຊ້ ${t.label} ແລ້ວ ປົດລັອກທຸກຢ່າງຮຽບຮ້ອຍ ✨', 'mn': '${t.label} идэвхжлээ. Бүх зүйл нээгдлээ ✨', 'ms': '${t.label} aktif. Semuanya telah dibuka ✨', 'my': '${t.label} စတင်ပါပြီ။ အားလုံး ဖွင့်ပြီးပါပြီ ✨', 'nl': '${t.label} is actief. Alles is ontgrendeld ✨', 'pl': 'Plan ${t.label} jest aktywny. Wszystko odblokowane ✨', 'pt': '${t.label} ativado. Tudo desbloqueado ✨', 'ru': '${t.label} активен. Всё открыто ✨', 'th': 'เปิดใช้ ${t.label} แล้ว ปลดล็อกทุกอย่างเรียบร้อย ✨', 'tr': '${t.label} açık. Her şeyin kilidi açıldı ✨', 'uz': '${t.label} yoqildi. Hammasi ochiq ✨', 'vi': '${t.label} đã bật. Mọi thứ đã được mở khóa ✨'} /*END*/)),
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
          label: tr('출시되면 쓰고 싶어요', "I'd like this at launch",
              ja: 'リリースされたら使いたい',
              zh: '上线后我想用',
              tw: '上線後我想用'),
          height: 42,
          gradient: AppColors.brandSunset,
          onTap: () {
            HapticFeedback.mediumImpact();
            ChatlishApi.logEvent('paywall_want');
            Navigator.of(context).maybePop();
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(tr('고마워요! 아직 결제는 열리지 않았어요. 관심을 기록해 둘게요.',
                    "Thanks! Billing isn't open yet. We've noted your interest.",
                        ja: 'ありがとうございます！まだ決済は始まっていません。ご関心を記録しておきます。',
                        zh: '谢谢！付款功能尚未开放，我们已记下你的意向。',
                        tw: '謝謝！付款功能尚未開放，我們已記下你的意願。'))));
          },
        );
      }
      return GradientButton(
        label: tr('${t.label} 시작하기 (시험)', 'Start ${t.label} (test)',
            ja: '${t.label}を始める（テスト）',
            zh: '开始使用 ${t.label}（测试）',
            tw: '開始使用 ${t.label}（測試）', /*L10N*/ x: {'ar': 'ابدأ ${t.label} (تجريبي)', 'de': '${t.label} starten (Test)', 'el': 'Έναρξη ${t.label} (δοκιμή)', 'es': 'Empezar ${t.label} (prueba)', 'fa': 'شروع ${t.label} (آزمایشی)', 'fil': 'Simulan ang ${t.label} (test)', 'fr': 'Démarrer ${t.label} (test)', 'hi': '${t.label} शुरू करें (टेस्ट)', 'hu': '${t.label} indítása (teszt)', 'id': 'Mulai ${t.label} (uji)', 'it': 'Avvia ${t.label} (test)', 'kk': '${t.label} бастау (сынақ)', 'km': 'ចាប់ផ្ដើម ${t.label} (សាកល្បង)', 'lo': 'ເລີ່ມ ${t.label} (ທົດສອບ)', 'mn': '${t.label} эхлүүлэх (туршилт)', 'ms': 'Mulakan ${t.label} (ujian)', 'my': '${t.label} စတင်ရန် (စမ်းသပ်)', 'nl': '${t.label} starten (test)', 'pl': 'Włącz ${t.label} (test)', 'pt': 'Começar ${t.label} (teste)', 'ru': 'Начать ${t.label} (тест)', 'th': 'เริ่ม ${t.label} (ทดสอบ)', 'tr': '${t.label} başlat (test)', 'uz': '${t.label} ni boshlash (sinov)', 'vi': 'Bắt đầu ${t.label} (thử nghiệm)'} /*END*/),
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
                    ? tr('연간 · 7일 무료로 시작', 'Yearly · start 7 days free',
                        ja: '年額 · 7日間無料で始める',
                        zh: '年付 · 免费试用 7 天',
                        tw: '年繳 · 免費試用 7 天')
                    : tr('연간 ${purchases.price(PurchaseService.yearly)}', 'Yearly ${purchases.price(PurchaseService.yearly)}',
                        ja: '年額 ${purchases.price(PurchaseService.yearly)}',
                        zh: '年付 ${purchases.price(PurchaseService.yearly)}',
                        tw: '年繳 ${purchases.price(PurchaseService.yearly)}', /*L10N*/ x: {'ar': 'سنوي ${purchases.price(PurchaseService.yearly)}', 'de': 'Jährlich ${purchases.price(PurchaseService.yearly)}', 'el': 'Ετήσιο ${purchases.price(PurchaseService.yearly)}', 'es': 'Anual ${purchases.price(PurchaseService.yearly)}', 'fa': 'سالانه ${purchases.price(PurchaseService.yearly)}', 'fil': 'Yearly ${purchases.price(PurchaseService.yearly)}', 'fr': 'Annuel ${purchases.price(PurchaseService.yearly)}', 'hi': 'सालाना ${purchases.price(PurchaseService.yearly)}', 'hu': 'Éves: ${purchases.price(PurchaseService.yearly)}', 'id': 'Tahunan ${purchases.price(PurchaseService.yearly)}', 'it': 'Annuale ${purchases.price(PurchaseService.yearly)}', 'kk': 'Жылдық ${purchases.price(PurchaseService.yearly)}', 'km': 'ប្រចាំឆ្នាំ ${purchases.price(PurchaseService.yearly)}', 'lo': 'ລາຍປີ ${purchases.price(PurchaseService.yearly)}', 'mn': 'Жилээр ${purchases.price(PurchaseService.yearly)}', 'ms': 'Tahunan ${purchases.price(PurchaseService.yearly)}', 'my': 'နှစ်စဉ် ${purchases.price(PurchaseService.yearly)}', 'nl': 'Jaarlijks ${purchases.price(PurchaseService.yearly)}', 'pl': 'Rocznie ${purchases.price(PurchaseService.yearly)}', 'pt': 'Anual ${purchases.price(PurchaseService.yearly)}', 'ru': 'Год ${purchases.price(PurchaseService.yearly)}', 'th': 'รายปี ${purchases.price(PurchaseService.yearly)}', 'tr': 'Yıllık ${purchases.price(PurchaseService.yearly)}', 'uz': 'Yillik ${purchases.price(PurchaseService.yearly)}', 'vi': 'Theo năm ${purchases.price(PurchaseService.yearly)}'} /*END*/),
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
                    child: Text(tr('월간 ${purchases.price(PurchaseService.monthly)}', 'Monthly ${purchases.price(PurchaseService.monthly)}',
                        ja: '月額 ${purchases.price(PurchaseService.monthly)}',
                        zh: '月付 ${purchases.price(PurchaseService.monthly)}',
                        tw: '月繳 ${purchases.price(PurchaseService.monthly)}', /*L10N*/ x: {'ar': 'شهري ${purchases.price(PurchaseService.monthly)}', 'de': 'Monatlich ${purchases.price(PurchaseService.monthly)}', 'el': 'Μηνιαίο ${purchases.price(PurchaseService.monthly)}', 'es': 'Mensual ${purchases.price(PurchaseService.monthly)}', 'fa': 'ماهانه ${purchases.price(PurchaseService.monthly)}', 'fil': 'Monthly ${purchases.price(PurchaseService.monthly)}', 'fr': 'Mensuel ${purchases.price(PurchaseService.monthly)}', 'hi': 'मासिक ${purchases.price(PurchaseService.monthly)}', 'hu': 'Havi: ${purchases.price(PurchaseService.monthly)}', 'id': 'Bulanan ${purchases.price(PurchaseService.monthly)}', 'it': 'Mensile ${purchases.price(PurchaseService.monthly)}', 'kk': 'Айлық ${purchases.price(PurchaseService.monthly)}', 'km': 'ប្រចាំខែ ${purchases.price(PurchaseService.monthly)}', 'lo': 'ລາຍເດືອນ ${purchases.price(PurchaseService.monthly)}', 'mn': 'Сараар ${purchases.price(PurchaseService.monthly)}', 'ms': 'Bulanan ${purchases.price(PurchaseService.monthly)}', 'my': 'လစဉ် ${purchases.price(PurchaseService.monthly)}', 'nl': 'Maandelijks ${purchases.price(PurchaseService.monthly)}', 'pl': 'Miesięcznie ${purchases.price(PurchaseService.monthly)}', 'pt': 'Mensal ${purchases.price(PurchaseService.monthly)}', 'ru': 'Месяц ${purchases.price(PurchaseService.monthly)}', 'th': 'รายเดือน ${purchases.price(PurchaseService.monthly)}', 'tr': 'Aylık ${purchases.price(PurchaseService.monthly)}', 'uz': 'Oylik ${purchases.price(PurchaseService.monthly)}', 'vi': 'Theo tháng ${purchases.price(PurchaseService.monthly)}'} /*END*/),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            TextButton(
              onPressed: purchases.restore,
              child: Text(tr('구매 복원', 'Restore purchases',
                  ja: '購入を復元',
                  zh: '恢复购买',
                  tw: '恢復購買'),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkFaint)),
            ),
          ],
        ),
      ),
    );
  }
}
