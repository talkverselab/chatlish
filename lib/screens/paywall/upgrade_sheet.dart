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
        Tier.pro: [
          tr('AI 추천 문장 B2 열기', 'Unlock AI suggested sentences at B2',
              ja: 'AIおすすめ文のB2を解放',
              zh: '解锁 B2 AI推荐句子',
              tw: '解鎖 B2 AI 推薦句子', /*L10N*/ x: {'ar': 'افتح جمل AI المقترحة بمستوى B2', 'de': 'AI-Satzvorschläge auf B2 freischalten', 'el': 'Ξεκλείδωσε τις προτάσεις AI επιπέδου B2', 'es': 'Desbloquea las frases sugeridas por AI de nivel B2', 'fa': 'باز کردن جمله‌های پیشنهادی AI در سطح B2', 'fil': 'I-unlock ang mga mungkahing pangungusap ng AI sa B2', 'fr': 'Débloque les phrases suggérées par l’AI niveau B2', 'hi': 'B2 स्तर के AI सुझाए वाक्य खोलें', 'hu': 'B2 szintű AI-javaslatok feloldása', 'id': 'Buka kalimat saran AI level B2', 'it': 'Sblocca le frasi suggerite dall’AI di livello B2', 'pl': 'Odblokuj podpowiedzi AI na poziomie B2', 'pt': 'Desbloqueie as frases sugeridas pela AI no nível B2', 'ru': 'Открой подсказки AI уровня B2', 'th': 'ปลดล็อกประโยคแนะนำจาก AI ระดับ B2', 'tr': 'B2 düzeyindeki AI cümle önerilerinin kilidini aç', 'vi': 'Mở khóa câu gợi ý AI trình độ B2', 'kk': 'B2 деңгейіндегі AI ұсынған сөйлемдерді ашу', 'km': 'ដោះសោប្រយោគណែនាំពី AI កម្រិត B2', 'lo': 'ປົດລັອກປະໂຫຍກແນະນຳຈາກ AI ລະດັບ B2', 'mn': 'B2 түвшний AI-ийн санал болгосон өгүүлбэрийг нээх', 'ms': 'Buka kunci ayat cadangan AI tahap B2', 'my': 'B2 အဆင့် AI အကြံပြု ဝါကျများ ဖွင့်ရန်', 'nl': 'Ontgrendel AI-zinsuggesties op B2', 'uz': 'B2 darajasidagi AI tavsiya etgan gaplarni ochish'} /*END*/),
          tr('대화 리포트 무제한 · 약점 전체 공개', 'Unlimited conversation reports · every weak point shown',
              ja: '会話レポート無制限 · 弱点をすべて表示',
              zh: '对话报告无限次 · 显示全部弱点',
              tw: '對話報告無限次 · 顯示全部弱點'),
          tr('무료 기능(대화·번역·음성 메시지·코치)은 그대로', 'Free features (chat, translation, voice messages, coaches) stay free',
              ja: '無料機能（会話・翻訳・音声メッセージ・コーチ）はそのまま',
              zh: '免费功能（对话、翻译、语音消息、教练）照常免费',
              tw: '免費功能（對話、翻譯、語音訊息、教練）照常免費'),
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
                  Text('chatlish+', style: AppType.serif(24)),
                  const SizedBox(height: 4),
                  // 가격은 스토어가 준 그 나라 값으로만 적는다(2026-12-13 — 달러 고정 문구가 버튼의 현지 통화와 어긋났다). 못 받았으면 적지 않는다.
                  if (purchases.price(PurchaseService.yearly) != null && purchases.price(PurchaseService.monthly) != null)
                    Text(
                        '${tr('연간 {y} · 월간 {m}', 'Yearly {y} · Monthly {m}', ja: '年額 {y} · 月額 {m}', zh: '年付 {y} · 月付 {m}', tw: '年繳 {y} · 月繳 {m}', /*L10N*/ x: {'ar': 'سنويًا {y} · شهريًا {m}', 'de': 'Jährlich {y} · Monatlich {m}', 'el': 'Ετήσια {y} · Μηνιαία {m}', 'es': 'Anual {y} · Mensual {m}', 'fa': 'سالانه {y} · ماهانه {m}', 'fil': 'Taunan {y} · Buwanan {m}', 'fr': 'Annuel {y} · Mensuel {m}', 'hi': 'वार्षिक {y} · मासिक {m}', 'hu': 'Éves {y} · Havi {m}', 'id': 'Tahunan {y} · Bulanan {m}', 'it': 'Annuale {y} · Mensile {m}', 'pl': 'Rocznie {y} · Miesięcznie {m}', 'pt': 'Anual {y} · Mensal {m}', 'ru': 'В год {y} · В месяц {m}', 'th': 'รายปี {y} · รายเดือน {m}', 'tr': 'Yıllık {y} · Aylık {m}', 'vi': 'Theo năm {y} · Theo tháng {m}'} /*END*/).replaceAll('{y}', purchases.price(PurchaseService.yearly)!).replaceAll('{m}', purchases.price(PurchaseService.monthly)!)}\n${tr('처음 구독하면 연간은 3일 무료 체험', '3-day free trial on yearly for new subscribers', ja: '初めての購読なら年額プランは3日間無料体験', zh: '首次订阅年付方案可免费试用 3 天', tw: '首次訂閱年繳方案可免費試用 3 天', /*L10N*/ x: {'ar': 'تجربة مجانية لمدة 3 أيام للاشتراك السنوي للمشتركين الجدد', 'de': '3 Tage kostenlos testen beim Jahresabo für Neuabonnenten', 'el': 'Δωρεάν δοκιμή 3 ημερών στην ετήσια συνδρομή για νέους συνδρομητές', 'es': 'Prueba gratis de 3 días en el plan anual para nuevos suscriptores', 'fa': '۳ روز آزمایش رایگان برای اشتراک سالانه، ویژه مشترکان جدید', 'fil': '3 araw na libreng trial sa taunang plan para sa mga bagong subscriber', 'fr': 'Essai gratuit de 3 jours sur l\'offre annuelle pour les nouveaux abonnés', 'hi': 'नए सब्सक्राइबर के लिए वार्षिक प्लान पर 3 दिन का मुफ़्त ट्रायल', 'hu': '3 napos ingyenes próba az éves csomaggal új előfizetőknek', 'id': 'Uji coba gratis 3 hari untuk paket tahunan bagi pelanggan baru', 'it': 'Prova gratuita di 3 giorni sul piano annuale per i nuovi abbonati', 'pl': '3-dniowy bezpłatny okres próbny planu rocznego dla nowych subskrybentów', 'pt': 'Teste grátis de 3 dias no plano anual para novos assinantes', 'ru': '3 дня бесплатно на годовой подписке для новых подписчиков', 'th': 'ทดลองใช้ฟรี 3 วันสำหรับแพ็กเกจรายปี เมื่อสมัครครั้งแรก', 'tr': 'Yeni aboneler için yıllık planda 3 günlük ücretsiz deneme', 'vi': 'Dùng thử miễn phí 3 ngày gói năm cho người đăng ký lần đầu', 'kk': 'Жаңа жазылушыларға жылдық жазылымда 3 күн тегін', 'km': 'សាកល្បងឥតគិតថ្លៃ 3 ថ្ងៃលើគម្រោងប្រចាំឆ្នាំ សម្រាប់អ្នកជាវថ្មី', 'lo': 'ທົດລອງໃຊ້ຟຣີ 3 ມື້ສຳລັບແພັກເກັດລາຍປີ ເມື່ອສະໝັກຄັ້ງທຳອິດ', 'mn': 'Шинэ захиалагчдын жилийн захиалгад 3 өдрийн үнэгүй туршилт', 'ms': 'Percubaan percuma 3 hari untuk tahunan bagi pelanggan baharu', 'my': 'စာရင်းသွင်းသူအသစ်များအတွက် နှစ်စဉ်အစီအစဉ်ကို 3 ရက် အခမဲ့ စမ်းသုံးနိုင်ပါတယ်', 'nl': '3 dagen gratis proberen bij jaarabonnement voor nieuwe abonnees', 'uz': 'Yangi obunachilar uchun yillik tarifda 3 kunlik bepul sinov'} /*END*/)}',
                        style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            // 무료로 되는 범위를 먼저 적는다 — '무제한'·'B2 열기'의 기준이 보이게(2026-12-13).
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 0),
              child: Align(alignment: AlignmentDirectional.centerStart, child: Text(tr('무료: 추천 문장 A2·B1, 대화 리포트 하루 1장', 'Free: A2 and B1 suggested replies, one conversation report a day', ja: '無料：おすすめ文 A2·B1、会話レポート 1日1枚', zh: '免费：推荐句 A2·B1，对话报告每天1份', tw: '免費：推薦句 A2·B1，對話報告每天1份', /*L10N*/ x: {'ar': 'مجانًا: ردود مقترحة A2·B1، وتقرير محادثة واحد يوميًا', 'de': 'Kostenlos: Antwortvorschläge A2·B1, ein Gesprächsbericht pro Tag', 'el': 'Δωρεάν: προτεινόμενες απαντήσεις A2·B1, μία αναφορά συνομιλίας την ημέρα', 'es': 'Gratis: respuestas sugeridas A2·B1, un informe de conversación al día', 'fa': 'رایگان: پاسخ‌های پیشنهادی A2·B1، روزی یک گزارش گفتگو', 'fil': 'Libre: mga mungkahing sagot A2·B1, isang ulat ng usapan bawat araw', 'fr': 'Gratuit : réponses suggérées A2·B1, un rapport de conversation par jour', 'hi': 'मुफ़्त: सुझाए गए जवाब A2·B1, रोज़ एक बातचीत रिपोर्ट', 'hu': 'Ingyenes: javasolt válaszok A2·B1, napi egy beszélgetési jelentés', 'id': 'Gratis: saran balasan A2·B1, satu laporan percakapan per hari', 'it': 'Gratis: risposte suggerite A2·B1, un report di conversazione al giorno', 'pl': 'Za darmo: sugerowane odpowiedzi A2·B1, jeden raport z rozmowy dziennie', 'pt': 'Grátis: respostas sugeridas A2·B1, um relatório de conversa por dia', 'ru': 'Бесплатно: предложенные ответы A2·B1, один отчёт о беседе в день', 'th': 'ฟรี: ประโยคแนะนำ A2·B1, รายงานบทสนทนาวันละ 1 ฉบับ', 'tr': 'Ücretsiz: A2·B1 önerilen yanıtlar, günde bir sohbet raporu', 'vi': 'Miễn phí: câu gợi ý A2·B1, mỗi ngày một báo cáo hội thoại', 'kk': 'Тегін: A2 және B1 ұсынылған сөйлемдер, күніне бір әңгіме есебі', 'km': 'ឥតគិតថ្លៃ៖ ប្រយោគណែនាំ A2 និង B1 និងរបាយការណ៍សន្ទនាមួយក្នុងមួយថ្ងៃ', 'lo': 'ຟຣີ: ປະໂຫຍກແນະນຳ A2 ແລະ B1, ລາຍງານການສົນທະນາມື້ລະ 1 ສະບັບ', 'mn': 'Үнэгүй: A2, B1 түвшний санал болгосон хариулт, өдөрт нэг ярианы тайлан', 'ms': 'Percuma: ayat cadangan A2 dan B1, satu laporan perbualan sehari', 'my': 'အခမဲ့: A2 နဲ့ B1 အကြံပြု ဝါကျများ၊ တစ်ရက် စကားပြော အစီရင်ခံစာ တစ်ခု', 'nl': 'Gratis: zinsuggesties op A2 en B1, één gespreksrapport per dag', 'uz': 'Bepul: A2 va B1 tavsiya etilgan javoblar, kuniga bitta suhbat hisoboti'} /*END*/), style: AppType.micro)),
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
                          ? tr('구독은 해지하지 않으면 같은 기간·가격으로 자동 갱신돼요. 갱신 24시간 전까지 스토어 설정에서 해지할 수 있어요.', 'Subscriptions renew automatically at the same price and period unless cancelled. Cancel at least 24 hours before renewal in your store settings.', ja: '購読は解約しない限り、同じ期間・価格で自動更新されます。更新の24時間前までにストアの設定から解約できます。', zh: '订阅如未取消，将按相同周期和价格自动续订。请在续订前至少 24 小时于商店设置中取消。', tw: '訂閱若未取消，將以相同期間與價格自動續訂。請在續訂前至少 24 小時於商店設定中取消。', /*L10N*/ x: {'ar': 'تتجدد الاشتراكات تلقائيًا بنفس السعر والمدة ما لم يتم إلغاؤها. يمكنك الإلغاء من إعدادات المتجر قبل 24 ساعة على الأقل من موعد التجديد.', 'de': 'Abos verlängern sich automatisch zum gleichen Preis und Zeitraum, sofern sie nicht gekündigt werden. Kündige mindestens 24 Stunden vor der Verlängerung in den Store-Einstellungen.', 'el': 'Οι συνδρομές ανανεώνονται αυτόματα με την ίδια τιμή και διάρκεια, εκτός αν ακυρωθούν. Ακυρώστε τουλάχιστον 24 ώρες πριν από την ανανέωση στις ρυθμίσεις του store.', 'es': 'Las suscripciones se renuevan automáticamente con el mismo precio y periodo, salvo que se cancelen. Cancela al menos 24 horas antes de la renovación en los ajustes de la tienda.', 'fa': 'اشتراک‌ها در صورت لغو نشدن، با همان قیمت و دوره به‌طور خودکار تمدید می‌شوند. حداقل ۲۴ ساعت پیش از تمدید، از تنظیمات فروشگاه لغو کنید.', 'fil': 'Awtomatikong nare-renew ang subscription sa parehong presyo at panahon maliban kung kanselahin. Magkansela nang hindi bababa sa 24 oras bago ang renewal sa settings ng store.', 'fr': 'Les abonnements se renouvellent automatiquement au même prix et pour la même durée, sauf résiliation. Résiliez au moins 24 heures avant le renouvellement dans les réglages de la boutique.', 'hi': 'रद्द न करने पर सब्सक्रिप्शन उसी कीमत और अवधि के लिए अपने आप रिन्यू हो जाता है। रिन्यूअल से कम से कम 24 घंटे पहले स्टोर सेटिंग्स में रद्द करें।', 'hu': 'Az előfizetés lemondás hiányában automatikusan megújul ugyanazon az áron és időtartamra. A megújulás előtt legalább 24 órával mondd le az áruház beállításaiban.', 'id': 'Langganan diperpanjang otomatis dengan harga dan periode yang sama kecuali dibatalkan. Batalkan paling lambat 24 jam sebelum perpanjangan di pengaturan store.', 'it': 'Gli abbonamenti si rinnovano automaticamente allo stesso prezzo e per lo stesso periodo, salvo disdetta. Disdici almeno 24 ore prima del rinnovo nelle impostazioni dello store.', 'pl': 'Subskrypcja odnawia się automatycznie w tej samej cenie i na ten sam okres, chyba że zostanie anulowana. Anuluj co najmniej 24 godziny przed odnowieniem w ustawieniach sklepu.', 'pt': 'As assinaturas são renovadas automaticamente pelo mesmo preço e período, a menos que sejam canceladas. Cancele pelo menos 24 horas antes da renovação nas configurações da loja.', 'ru': 'Подписка продлевается автоматически по той же цене и на тот же срок, если её не отменить. Отмените её не позднее чем за 24 часа до продления в настройках магазина.', 'th': 'การสมัครสมาชิกจะต่ออายุอัตโนมัติในราคาและระยะเวลาเดิม หากไม่ยกเลิก ยกเลิกได้ในการตั้งค่าสโตร์อย่างน้อย 24 ชั่วโมงก่อนต่ออายุ', 'tr': 'Abonelikler iptal edilmedikçe aynı fiyat ve süreyle otomatik olarak yenilenir. Yenilemeden en az 24 saat önce mağaza ayarlarından iptal edebilirsin.', 'vi': 'Gói đăng ký tự động gia hạn với cùng mức giá và thời hạn nếu không hủy. Hãy hủy trong cài đặt cửa hàng ít nhất 24 giờ trước khi gia hạn.', 'kk': 'Бас тартпасаңыз, жазылым сол бағамен және сол мерзімге автоматты түрде ұзартылады. Ұзартудан кемінде 24 сағат бұрын дүкен баптауларында бас тартыңыз.', 'km': 'ការជាវបន្តដោយស្វ័យប្រវត្តិក្នុងតម្លៃ និងរយៈពេលដដែល លុះត្រាតែបោះបង់។ សូមបោះបង់យ៉ាងតិច 24 ម៉ោងមុនការបន្ត ក្នុងការកំណត់ហាងកម្មវិធី។', 'lo': 'ການສະໝັກສະມາຊິກຈະຕໍ່ອາຍຸອັດຕະໂນມັດໃນລາຄາ ແລະ ໄລຍະເວລາເດີມ ຖ້າບໍ່ຍົກເລີກ ຍົກເລີກໄດ້ໃນການຕັ້ງຄ່າຮ້ານແອັບ ຢ່າງໜ້ອຍ 24 ຊົ່ວໂມງກ່ອນຕໍ່ອາຍຸ', 'mn': 'Захиалгыг цуцлаагүй бол ижил үнэ, хугацаагаар автоматаар сунгагдана. Сунгагдахаас дор хаяж 24 цагийн өмнө дэлгүүрийн тохиргооноос цуцална уу.', 'ms': 'Langganan diperbaharui secara automatik pada harga dan tempoh yang sama melainkan dibatalkan. Batalkan sekurang-kurangnya 24 jam sebelum pembaharuan dalam tetapan gedung anda.', 'my': 'စာရင်းသွင်းမှုကို မပယ်ဖျက်ရင် ဈေးနှုန်းနဲ့ ကာလအတူတူနဲ့ အလိုအလျောက် သက်တမ်းတိုးပါတယ်။ သက်တမ်းမတိုးမီ အနည်းဆုံး 24 နာရီကြိုပြီး စတိုးဆက်တင်များမှာ ပယ်ဖျက်ပါ။', 'nl': 'Abonnementen worden automatisch verlengd voor dezelfde prijs en periode, tenzij je opzegt. Zeg minstens 24 uur voor de verlenging op in je store-instellingen.', 'uz': 'Obuna bekor qilinmasa, xuddi shu narx va muddatga avtomatik yangilanadi. Yangilanishdan kamida 24 soat oldin doʻkon sozlamalarida bekor qiling.'} /*END*/)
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
                                tw: '或年繳 ${purchases.price(PurchaseService.yearly)}', /*L10N*/ x: {'ar': 'أو ${purchases.price(PurchaseService.yearly)} سنويًا', 'de': 'oder ${purchases.price(PurchaseService.yearly)} pro Jahr', 'el': 'ή ${purchases.price(PurchaseService.yearly)} τον χρόνο', 'es': 'o ${purchases.price(PurchaseService.yearly)} al año', 'fa': 'یا ${purchases.price(PurchaseService.yearly)} در سال', 'fil': 'o ${purchases.price(PurchaseService.yearly)} kada taon', 'fr': 'ou ${purchases.price(PurchaseService.yearly)} par an', 'hi': 'या ${purchases.price(PurchaseService.yearly)} सालाना', 'hu': 'vagy ${purchases.price(PurchaseService.yearly)} évente', 'id': 'atau ${purchases.price(PurchaseService.yearly)} per tahun', 'it': 'oppure ${purchases.price(PurchaseService.yearly)} all\'anno', 'pl': 'lub ${purchases.price(PurchaseService.yearly)} rocznie', 'pt': 'ou ${purchases.price(PurchaseService.yearly)} por ano', 'ru': 'или ${purchases.price(PurchaseService.yearly)} в год', 'th': 'หรือ ${purchases.price(PurchaseService.yearly)} ต่อปี', 'tr': 'veya yıllık ${purchases.price(PurchaseService.yearly)}', 'vi': 'hoặc ${purchases.price(PurchaseService.yearly)} mỗi năm', 'kk': 'немесе жылына ${purchases.price(PurchaseService.yearly)}', 'km': 'ឬ ${purchases.price(PurchaseService.yearly)} ក្នុងមួយឆ្នាំ', 'lo': 'ຫຼື ${purchases.price(PurchaseService.yearly)} ຕໍ່ປີ', 'mn': 'эсвэл жилд ${purchases.price(PurchaseService.yearly)}', 'ms': 'atau ${purchases.price(PurchaseService.yearly)} setahun', 'my': 'သို့မဟုတ် တစ်နှစ် ${purchases.price(PurchaseService.yearly)}', 'nl': 'of ${purchases.price(PurchaseService.yearly)} per jaar', 'uz': 'yoki yiliga ${purchases.price(PurchaseService.yearly)}'} /*END*/)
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
          tw: '${t.label} 已開啟！已全部解鎖 ✨', /*L10N*/ x: {'ar': '${t.label} مفعّل. كل شيء متاح لك ✨', 'de': '${t.label} ist aktiv. Alles ist freigeschaltet ✨', 'el': 'Το ${t.label} ενεργοποιήθηκε. Όλα ξεκλειδώθηκαν ✨', 'es': '${t.label} está activo. Todo está desbloqueado ✨', 'fa': '${t.label} فعال است. همه‌چیز باز شده ✨', 'fil': 'Naka-on na ang ${t.label}. Naka-unlock na ang lahat ✨', 'fr': '${t.label} est actif. Tout est débloqué ✨', 'hi': '${t.label} चालू है। सब कुछ अनलॉक है ✨', 'hu': '${t.label} bekapcsolva. Minden fel van oldva ✨', 'id': '${t.label} aktif. Semuanya sudah terbuka ✨', 'it': '${t.label} è attivo. Tutto sbloccato ✨', 'pl': 'Plan ${t.label} jest aktywny. Wszystko odblokowane ✨', 'pt': '${t.label} ativado. Tudo desbloqueado ✨', 'ru': '${t.label} активен. Всё открыто ✨', 'th': 'เปิดใช้ ${t.label} แล้ว ปลดล็อกทุกอย่างเรียบร้อย ✨', 'tr': '${t.label} açık. Her şeyin kilidi açıldı ✨', 'vi': '${t.label} đã bật. Mọi thứ đã được mở khóa ✨', 'kk': '${t.label} қосылды. Бәрі ашық ✨', 'km': '${t.label} បានបើកហើយ។ អ្វីៗទាំងអស់ត្រូវបានដោះសោ ✨', 'lo': 'ເປີດໃຊ້ ${t.label} ແລ້ວ ປົດລັອກທຸກຢ່າງຮຽບຮ້ອຍ ✨', 'mn': '${t.label} идэвхжлээ. Бүх зүйл нээгдлээ ✨', 'ms': '${t.label} aktif. Semuanya telah dibuka ✨', 'my': '${t.label} စတင်ပါပြီ။ အားလုံး ဖွင့်ပြီးပါပြီ ✨', 'nl': '${t.label} is actief. Alles is ontgrendeld ✨', 'uz': '${t.label} yoqildi. Hammasi ochiq ✨'} /*END*/)),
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
            tw: '開始使用 ${t.label}（測試）', /*L10N*/ x: {'ar': 'ابدأ ${t.label} (تجريبي)', 'de': '${t.label} starten (Test)', 'el': 'Έναρξη ${t.label} (δοκιμή)', 'es': 'Empezar ${t.label} (prueba)', 'fa': 'شروع ${t.label} (آزمایشی)', 'fil': 'Simulan ang ${t.label} (test)', 'fr': 'Démarrer ${t.label} (test)', 'hi': '${t.label} शुरू करें (टेस्ट)', 'hu': '${t.label} indítása (teszt)', 'id': 'Mulai ${t.label} (uji)', 'it': 'Avvia ${t.label} (test)', 'pl': 'Włącz ${t.label} (test)', 'pt': 'Começar ${t.label} (teste)', 'ru': 'Начать ${t.label} (тест)', 'th': 'เริ่ม ${t.label} (ทดสอบ)', 'tr': '${t.label} başlat (test)', 'vi': 'Bắt đầu ${t.label} (thử nghiệm)', 'kk': '${t.label} бастау (сынақ)', 'km': 'ចាប់ផ្ដើម ${t.label} (សាកល្បង)', 'lo': 'ເລີ່ມ ${t.label} (ທົດສອບ)', 'mn': '${t.label} эхлүүлэх (туршилт)', 'ms': 'Mulakan ${t.label} (ujian)', 'my': '${t.label} စတင်ရန် (စမ်းသပ်)', 'nl': '${t.label} starten (test)', 'uz': '${t.label} ni boshlash (sinov)'} /*END*/),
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
                    ? tr('연간 · 3일 무료로 시작', 'Yearly · start 3 days free',
                        ja: '年額 · 3日間無料で始める',
                        zh: '年付 · 免费试用 3 天',
                        tw: '年繳 · 免費試用 3 天')
                    : tr('연간 ${purchases.price(PurchaseService.yearly)}', 'Yearly ${purchases.price(PurchaseService.yearly)}',
                        ja: '年額 ${purchases.price(PurchaseService.yearly)}',
                        zh: '年付 ${purchases.price(PurchaseService.yearly)}',
                        tw: '年繳 ${purchases.price(PurchaseService.yearly)}', /*L10N*/ x: {'ar': 'سنوي ${purchases.price(PurchaseService.yearly)}', 'de': 'Jährlich ${purchases.price(PurchaseService.yearly)}', 'el': 'Ετήσιο ${purchases.price(PurchaseService.yearly)}', 'es': 'Anual ${purchases.price(PurchaseService.yearly)}', 'fa': 'سالانه ${purchases.price(PurchaseService.yearly)}', 'fil': 'Yearly ${purchases.price(PurchaseService.yearly)}', 'fr': 'Annuel ${purchases.price(PurchaseService.yearly)}', 'hi': 'सालाना ${purchases.price(PurchaseService.yearly)}', 'hu': 'Éves: ${purchases.price(PurchaseService.yearly)}', 'id': 'Tahunan ${purchases.price(PurchaseService.yearly)}', 'it': 'Annuale ${purchases.price(PurchaseService.yearly)}', 'pl': 'Rocznie ${purchases.price(PurchaseService.yearly)}', 'pt': 'Anual ${purchases.price(PurchaseService.yearly)}', 'ru': 'Год ${purchases.price(PurchaseService.yearly)}', 'th': 'รายปี ${purchases.price(PurchaseService.yearly)}', 'tr': 'Yıllık ${purchases.price(PurchaseService.yearly)}', 'vi': 'Theo năm ${purchases.price(PurchaseService.yearly)}', 'kk': 'Жылдық ${purchases.price(PurchaseService.yearly)}', 'km': 'ប្រចាំឆ្នាំ ${purchases.price(PurchaseService.yearly)}', 'lo': 'ລາຍປີ ${purchases.price(PurchaseService.yearly)}', 'mn': 'Жилээр ${purchases.price(PurchaseService.yearly)}', 'ms': 'Tahunan ${purchases.price(PurchaseService.yearly)}', 'my': 'နှစ်စဉ် ${purchases.price(PurchaseService.yearly)}', 'nl': 'Jaarlijks ${purchases.price(PurchaseService.yearly)}', 'uz': 'Yillik ${purchases.price(PurchaseService.yearly)}'} /*END*/),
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
                        tw: '月繳 ${purchases.price(PurchaseService.monthly)}', /*L10N*/ x: {'ar': 'شهري ${purchases.price(PurchaseService.monthly)}', 'de': 'Monatlich ${purchases.price(PurchaseService.monthly)}', 'el': 'Μηνιαίο ${purchases.price(PurchaseService.monthly)}', 'es': 'Mensual ${purchases.price(PurchaseService.monthly)}', 'fa': 'ماهانه ${purchases.price(PurchaseService.monthly)}', 'fil': 'Monthly ${purchases.price(PurchaseService.monthly)}', 'fr': 'Mensuel ${purchases.price(PurchaseService.monthly)}', 'hi': 'मासिक ${purchases.price(PurchaseService.monthly)}', 'hu': 'Havi: ${purchases.price(PurchaseService.monthly)}', 'id': 'Bulanan ${purchases.price(PurchaseService.monthly)}', 'it': 'Mensile ${purchases.price(PurchaseService.monthly)}', 'pl': 'Miesięcznie ${purchases.price(PurchaseService.monthly)}', 'pt': 'Mensal ${purchases.price(PurchaseService.monthly)}', 'ru': 'Месяц ${purchases.price(PurchaseService.monthly)}', 'th': 'รายเดือน ${purchases.price(PurchaseService.monthly)}', 'tr': 'Aylık ${purchases.price(PurchaseService.monthly)}', 'vi': 'Theo tháng ${purchases.price(PurchaseService.monthly)}', 'kk': 'Айлық ${purchases.price(PurchaseService.monthly)}', 'km': 'ប្រចាំខែ ${purchases.price(PurchaseService.monthly)}', 'lo': 'ລາຍເດືອນ ${purchases.price(PurchaseService.monthly)}', 'mn': 'Сараар ${purchases.price(PurchaseService.monthly)}', 'ms': 'Bulanan ${purchases.price(PurchaseService.monthly)}', 'my': 'လစဉ် ${purchases.price(PurchaseService.monthly)}', 'nl': 'Maandelijks ${purchases.price(PurchaseService.monthly)}', 'uz': 'Oylik ${purchases.price(PurchaseService.monthly)}'} /*END*/),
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
