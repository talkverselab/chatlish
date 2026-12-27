import '../people/hello_requests.dart';
import 'package:flutter/material.dart';

import '../../widgets/bot_avatar.dart';

import '../../data/bot_repository.dart';
import '../../l10n/tr.dart';
import '../search/bot_search_screen.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../../models/models.dart';
import '../../services/flashcard_service.dart';
import '../../services/memory_service.dart';
import '../flashcards/flashcard_screen.dart';
import '../../state/app_state.dart';
import '../../widgets/two_pane.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';
import 'chat_room.dart';
import '../../services/report_service.dart';
import '../profile/report_screen.dart';
import '../../services/people_service.dart';
import '../people/people_chat_screen.dart';
import '../people/person_widgets.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  int _seg = 0; // 0 전체, 1 사람, 2 AI (2026-12-27 — 전에는 전체·안 읽음)

  @override
  void initState() {
    super.initState();
    flashcards.addListener(_onCards);
    appState.addListener(_onCards); // 새 매칭이 생기면 목록 갱신
    reportService.addListener(_onCards);
    people.addListener(_onCards); // 사람 방의 새 메시지
    reportService.init().then((_) {
      _onCards();
      reportService.resume(appState.targetLang);
    });
  }

  void _onCards() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    flashcards.removeListener(_onCards);
    appState.removeListener(_onCards);
    reportService.removeListener(_onCards);
    people.removeListener(_onCards);
    super.dispose();
  }

  /// 대화 리포트(2026-11-26 사용자 "리포트 만들기는 메인에도") — 누르면 리포트 화면으로, 아직 없으면 바로 만들기 시작.
  Widget _reportBanner() {
    final lang = appState.targetLang;
    final r = reportService.saved(lang);
    final mine = reportService.waitingCount(lang);
    if (r == null && !reportService.running && mine < ReportService.minTurns)
      return const SizedBox.shrink();
    final String text;
    if (reportService.arrived && r != null) {
      text = tr(
        '새 대화 리포트가 도착했어요 · 눌러서 보기',
        'Your new conversation report is ready · tap to view',
        ja: '新しい会話レポートが届きました · タップして見る',
        zh: '新的对话报告已生成 · 点击查看',
        tw: '新的對話報告已產生 · 點一下查看',
      );
    } else if (reportService.queued) {
      text = tr(
        '대화 리포트 대기 중 · 만들어지면 알려 드려요',
        'Report in line · we’ll let you know when it’s ready',
        ja: '会話レポートは順番待ち · できたらお知らせします',
        zh: '对话报告排队中 · 生成后会通知你',
        tw: '對話報告排隊中 · 產生後會通知你',
      );
    } else if (reportService.running) {
      text = tr(
        '대화 리포트 만드는 중… ${reportService.elapsed}초',
        'Making your conversation report… ${reportService.elapsed}s',
        ja: '会話レポートを作成中… ${reportService.elapsed}秒',
        zh: '正在生成对话报告… ${reportService.elapsed} 秒',
        tw: '正在產生對話報告… ${reportService.elapsed} 秒',
        /*L10N*/ x: {
          'ar': 'جارٍ إعداد تقرير محادثاتك… ${reportService.elapsed} ث',
          'de':
              'Dein Gesprächsbericht wird erstellt… ${reportService.elapsed} s',
          'el': 'Ετοιμάζεται η αναφορά συνομιλίας… ${reportService.elapsed} δ.',
          'es':
              'Creando tu informe de conversación… ${reportService.elapsed} s',
          'fa': 'در حال ساخت گزارش گفت‌وگو… ${reportService.elapsed} ثانیه',
          'fil':
              'Ginagawa ang conversation report mo… ${reportService.elapsed}s',
          'fr':
              'Création de ton rapport de conversation… ${reportService.elapsed} s',
          'hi': 'आपकी बातचीत रिपोर्ट बन रही है… ${reportService.elapsed} सेकंड',
          'hu': 'Készül a beszélgetési jelentésed… ${reportService.elapsed} mp',
          'id': 'Membuat laporan percakapanmu… ${reportService.elapsed} dtk',
          'it':
              'Sto preparando il tuo report di conversazione… ${reportService.elapsed}s',
          'kk': 'Әңгіме есебі жасалуда… ${reportService.elapsed} с',
          'km': 'កំពុងបង្កើតរបាយការណ៍សន្ទនា… ${reportService.elapsed} វិនាទី',
          'lo': 'ກຳລັງສ້າງລາຍງານການສົນທະນາ… ${reportService.elapsed} ວິນາທີ',
          'mn': 'Ярианы тайланг бэлдэж байна… ${reportService.elapsed} сек',
          'ms': 'Membuat laporan perbualan anda… ${reportService.elapsed} saat',
          'my':
              'စကားပြော အစီရင်ခံစာ ပြုလုပ်နေပါတယ်… ${reportService.elapsed} စက္ကန့်',
          'nl': 'Je gespreksrapport wordt gemaakt… ${reportService.elapsed} s',
          'pl': 'Tworzę raport z rozmów… ${reportService.elapsed} s',
          'pt': 'Criando seu relatório de conversa… ${reportService.elapsed}s',
          'ru': 'Готовим отчёт о разговорах… ${reportService.elapsed} с',
          'th': 'กำลังสร้างรายงานบทสนทนา… ${reportService.elapsed} วินาที',
          'tr': 'Sohbet raporun hazırlanıyor… ${reportService.elapsed} sn',
          'uz':
              'Suhbat hisobotingiz tayyorlanmoqda… ${reportService.elapsed} soniya',
          'vi': 'Đang tạo báo cáo hội thoại… ${reportService.elapsed} giây',
        } /*END*/,
      );
    } else if (r != null) {
      text = mine >= ReportService.batch
          ? tr(
              '내 대화 리포트 · 새 문장 $mine개(다음 리포트 가능)',
              'My conversation report · $mine new sentences (next report ready)',
              ja: '会話レポート · 新しい文 $mine個（次のレポートを作成できます）',
              zh: '我的对话报告 · 新句子 $mine 个（可生成下一份报告）',
              tw: '我的對話報告 · 新句子 $mine 個（可產生下一份報告）',
              /*L10N*/ x: {
                'ar':
                    'تقرير محادثاتي · $mine جملة جديدة (التقرير التالي جاهز للإنشاء)',
                'de':
                    'Mein Gesprächsbericht · $mine neue Sätze (nächster Bericht möglich)',
                'el':
                    'Η αναφορά συνομιλίας μου · $mine νέες προτάσεις (διαθέσιμη η επόμενη αναφορά)',
                'es':
                    'Mi informe de conversación · $mine oraciones nuevas (siguiente informe listo)',
                'fa':
                    'گزارش گفت‌وگوی من · $mine جملهٔ تازه (گزارش بعدی آماده است)',
                'fil':
                    'Conversation report ko · $mine bagong pangungusap (puwede na ang susunod na report)',
                'fr':
                    'Mon rapport de conversation · $mine nouvelles phrases (prochain rapport prêt)',
                'hi':
                    'मेरी बातचीत रिपोर्ट · $mine नए वाक्य (अगली रिपोर्ट तैयार)',
                'hu':
                    'Beszélgetési jelentésem · $mine új mondat (jöhet a következő jelentés)',
                'id':
                    'Laporan percakapanku · $mine kalimat baru (laporan berikutnya siap dibuat)',
                'it':
                    'Il mio report di conversazione · $mine nuove frasi (prossimo report disponibile)',
                'kk':
                    'Менің әңгіме есебім · $mine жаңа сөйлем (келесі есепті жасауға болады)',
                'km':
                    'របាយការណ៍សន្ទនារបស់ខ្ញុំ · $mine ប្រយោគថ្មី (អាចបង្កើតរបាយការណ៍បន្ទាប់)',
                'lo':
                    'ລາຍງານການສົນທະນາຂອງຂ້ອຍ · ປະໂຫຍກໃໝ່ $mine ປະໂຫຍກ (ພ້ອມສ້າງລາຍງານຕໍ່ໄປ)',
                'mn':
                    'Миний ярианы тайлан · $mine шинэ өгүүлбэр (дараагийн тайлан гаргах боломжтой)',
                'ms':
                    'Laporan perbualan saya · $mine ayat baharu (laporan seterusnya sedia)',
                'my':
                    'ကျွန်ုပ်ရဲ့ စကားပြော အစီရင်ခံစာ · ဝါကျသစ် $mine ခု (နောက်အစီရင်ခံစာ ရနိုင်ပြီ)',
                'nl':
                    'Mijn gespreksrapport · $mine nieuwe zinnen (volgend rapport beschikbaar)',
                'pl':
                    'Mój raport z rozmów · nowe zdania: $mine (można zrobić kolejny raport)',
                'pt':
                    'Meu relatório de conversa · $mine frases novas (próximo relatório disponível)',
                'ru':
                    'Мой отчёт о разговорах · новых предложений: $mine (можно сделать следующий)',
                'th':
                    'รายงานบทสนทนาของฉัน · ประโยคใหม่ $mine ประโยค (พร้อมสร้างรายงานถัดไป)',
                'tr': 'Sohbet raporum · $mine yeni cümle (sonraki rapor hazır)',
                'uz':
                    'Suhbat hisobotim · $mine ta yangi gap (keyingi hisobot tayyor)',
                'vi':
                    'Báo cáo hội thoại của tôi · $mine câu mới (có thể tạo báo cáo tiếp theo)',
              } /*END*/,
            )
          : tr(
              '내 대화 리포트 보기 · ${r.at.month}월 ${r.at.day}일',
              'View my conversation report · ${r.at.month}/${r.at.day}',
              ja: '会話レポートを見る · ${r.at.month}月${r.at.day}日',
              zh: '查看我的对话报告 · ${r.at.month}月${r.at.day}日',
              tw: '查看我的對話報告 · ${r.at.month}月${r.at.day}日',
              /*L10N*/ x: {
                'ar': 'عرض تقرير محادثاتي · ${r.at.day}/${r.at.month}',
                'de':
                    'Meinen Gesprächsbericht ansehen · ${r.at.day}.${r.at.month}.',
                'el':
                    'Δες την αναφορά συνομιλίας μου · ${r.at.day}/${r.at.month}',
                'es':
                    'Ver mi informe de conversación · ${r.at.day}/${r.at.month}',
                'fa': 'دیدن گزارش گفت‌وگوی من · ${r.at.month}/${r.at.day}',
                'fil':
                    'Tingnan ang conversation report ko · ${r.at.month}/${r.at.day}',
                'fr':
                    'Voir mon rapport de conversation · ${r.at.day}/${r.at.month}',
                'hi': 'मेरी बातचीत रिपोर्ट देखें · ${r.at.day}/${r.at.month}',
                'hu':
                    'Beszélgetési jelentésem megnyitása · ${r.at.month}. ${r.at.day}.',
                'id': 'Lihat laporan percakapanku · ${r.at.day}/${r.at.month}',
                'it':
                    'Vedi il mio report di conversazione · ${r.at.day}/${r.at.month}',
                'kk': 'Әңгіме есебімді көру · ${r.at.day}.${r.at.month}',
                'km': 'មើលរបាយការណ៍សន្ទនារបស់ខ្ញុំ · ${r.at.day}/${r.at.month}',
                'lo':
                    'ເບິ່ງລາຍງານການສົນທະນາຂອງຂ້ອຍ · ${r.at.day}/${r.at.month}',
                'mn': 'Миний ярианы тайланг үзэх · ${r.at.month}/${r.at.day}',
                'ms':
                    'Lihat laporan perbualan saya · ${r.at.day}/${r.at.month}',
                'my':
                    'ကျွန်ုပ်ရဲ့ စကားပြော အစီရင်ခံစာ ကြည့်ရန် · ${r.at.day}/${r.at.month}',
                'nl':
                    'Mijn gespreksrapport bekijken · ${r.at.day}-${r.at.month}',
                'pl': 'Zobacz mój raport z rozmów · ${r.at.day}.${r.at.month}',
                'pt':
                    'Ver meu relatório de conversa · ${r.at.day}/${r.at.month}',
                'ru': 'Мой отчёт о разговорах · ${r.at.day}.${r.at.month}',
                'th': 'ดูรายงานบทสนทนาของฉัน · ${r.at.day}/${r.at.month}',
                'tr': 'Sohbet raporumu gör · ${r.at.day}/${r.at.month}',
                'uz': 'Suhbat hisobotimni koʻrish · ${r.at.day}.${r.at.month}',
                'vi':
                    'Xem báo cáo hội thoại của tôi · ${r.at.day}/${r.at.month}',
              } /*END*/,
            );
    } else {
      text = tr(
        '내 대화로 리포트 만들기 · 문장 $mine개',
        'Make a report from my chats · $mine sentences',
        ja: '自分の会話からレポートを作る · 文 $mine個',
        zh: '用我的对话生成报告 · $mine 个句子',
        tw: '用我的對話產生報告 · $mine 個句子',
        /*L10N*/ x: {
          'ar': 'أنشئ تقريرًا من محادثاتي · $mine جملة',
          'de': 'Bericht aus meinen Chats erstellen · $mine Sätze',
          'el': 'Φτιάξε αναφορά από τις συνομιλίες μου · $mine προτάσεις',
          'es': 'Crear un informe con mis chats · $mine oraciones',
          'fa': 'ساخت گزارش از گفت‌وگوهایم · $mine جمله',
          'fil': 'Gumawa ng report mula sa mga chat ko · $mine pangungusap',
          'fr': 'Créer un rapport à partir de mes discussions · $mine phrases',
          'hi': 'मेरी चैट से रिपोर्ट बनाएँ · $mine वाक्य',
          'hu': 'Jelentés készítése a beszélgetéseimből · $mine mondat',
          'id': 'Buat laporan dari obrolanku · $mine kalimat',
          'it': 'Crea un report dalle mie chat · $mine frasi',
          'kk': 'Чаттарымнан есеп жасау · $mine сөйлем',
          'km': 'បង្កើតរបាយការណ៍ពីការជជែករបស់ខ្ញុំ · $mine ប្រយោគ',
          'lo': 'ສ້າງລາຍງານຈາກແຊັດຂອງຂ້ອຍ · $mine ປະໂຫຍກ',
          'mn': 'Чатаасаа тайлан гаргах · $mine өгүүлбэр',
          'ms': 'Buat laporan daripada sembang saya · $mine ayat',
          'my': 'ကျွန်ုပ်ရဲ့ ချတ်တွေကနေ အစီရင်ခံစာ လုပ်ရန် · ဝါကျ $mine ခု',
          'nl': 'Rapport maken van mijn chats · $mine zinnen',
          'pl': 'Zrób raport z moich rozmów · zdania: $mine',
          'pt': 'Criar relatório das minhas conversas · $mine frases',
          'ru': 'Сделать отчёт по моим чатам · предложений: $mine',
          'th': 'สร้างรายงานจากแชตของฉัน · $mine ประโยค',
          'tr': 'Sohbetlerimden rapor oluştur · $mine cümle',
          'uz': 'Suhbatlarimdan hisobot yaratish · $mine ta gap',
          'vi': 'Tạo báo cáo từ các cuộc trò chuyện · $mine câu',
        } /*END*/,
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
      child: Tappable(
        scale: 0.985,
        onTap: () {
          reportService.ackArrived();
          if (r == null &&
              !reportService.running &&
              !reportService.needsUpgrade(lang))
            reportService.generate(lang);
          openScreen(context, (_) => const ReportScreen());
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                size: 18,
                color: AppColors.indigo,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.inkFaint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 방을 나간 뒤 자동으로 만들어진 카드 알림 — 탭하면 플래시카드로.
  Widget _cardsBanner() {
    final n = flashcards.newSinceSeen;
    final due = flashcards.due.length;
    if (n == 0 && due == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
      child: Tappable(
        scale: 0.985,
        onTap: () => openScreen(context, (_) => const FlashcardScreen()),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.tealSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.style_rounded,
                size: 18,
                color: AppColors.tealDeep,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  n > 0
                      ? tr(
                          '대화에서 새 플래시카드 $n장이 생겼어요',
                          n == 1
                              ? '1 new flashcard from your chats'
                              : '$n new flashcards from your chats',
                          ja: '会話から新しいフラッシュカードが$n枚できました',
                          zh: '从对话中新增了 $n 张闪卡',
                          tw: '從對話中新增了 $n 張單字卡',
                        )
                      : tr(
                          '오늘 복습할 카드 $due장',
                          due == 1
                              ? '1 card to review today'
                              : '$due cards to review today',
                          ja: '今日復習するカード $due枚',
                          zh: '今天要复习的卡片 $due 张',
                          tw: '今天要複習的卡片 $due 張',
                        ),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.tealDeep,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.tealDeep,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 페르소나 스레드는 온보딩에서 고른 AI 친구를 따라간다 (언어 포함).
    final p = appState.persona;
    final pLang = p.id == 'coach' ? appState.targetLang : p.targetLang;
    final personaThread = ChatThread(
      name: '${p.name} · ${p.tagline}',
      photoSeed: p.avatarSeed,
      last: chatMemory.lastText('persona:${p.id}') ?? personaOpener(p.id),
      time: '',
      unread: 0,
      online: true,
      isPersona: true,
      nativeLang: pLang,
      learningLang: pLang,
      needsReply: false,
    );
    // 콜드스타트: 목록 = 기본 AI 친구 + 매칭된 AI 봇. (가짜 사람 스레드는 뺐다 — AI 는 AI 로 표시)
    final botThreads = [
      for (final b
          in appState.matchedBots.map(BotRepository.byId).whereType<Bot>())
        ChatThread(
          name: '${b.name} · ${b.subtitle}',
          photoSeed: b.id,
          last: chatMemory.lastText('bot:${b.id}') ?? b.opener,
          time: '',
          unread: 0,
          online: true,
          isPersona: true,
          nativeLang: b.lang,
          learningLang: b.lang,
          botId: b.id,
        ),
    ];
    final all = [...botThreads, personaThread];
    final threads = _seg == 1 ? <ChatThread>[] : all;
    // 사람 방(언어 친구)은 목록 맨 위에. AI 방과 구분해 '사람' 표시를 붙인다.
    final humans = _seg == 2 ? <PeopleMatch>[] : people.matches;
    final head = _seg == 2 ? 0 : 1; // 받은 인사(대화 요청함)는 목록 맨 위에
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 12, 2),
            child: Row(
              children: [
                Text(
                  tr('대화', 'Chats', ja: 'チャット', zh: '聊天', tw: '聊天'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                const SizedBox(height: 48),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
            child: BotSearchEntry(
              key: const Key('chats_search'),
              onClosed: () => setState(() {}),
            ),
          ),
          _cardsBanner(),
          _reportBanner(),
          const SizedBox(height: 4),
          _segmented(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 2),
            child: Text(
              tr(
                '메시지는 30일 뒤 지워져요',
                'Messages are deleted after 30 days',
                ja: 'メッセージは30日後に削除されます',
                zh: '消息会在 30 天后删除',
                tw: '訊息會在 30 天後刪除',
                x: {
                  'ar': 'تُحذف الرسائل بعد 30 يومًا',
                  'de': 'Nachrichten werden nach 30 Tagen gelöscht',
                  'el': 'Τα μηνύματα διαγράφονται μετά από 30 ημέρες',
                  'es': 'Los mensajes se borran después de 30 días',
                  'fa': 'پیام‌ها پس از ۳۰ روز پاک می‌شوند',
                  'fil': 'Nabubura ang mga mensahe pagkalipas ng 30 araw',
                  'fr': 'Les messages sont supprimés après 30 jours',
                  'hi': 'संदेश 30 दिन बाद हट जाते हैं',
                  'hu': 'Az üzenetek 30 nap után törlődnek',
                  'id': 'Pesan dihapus setelah 30 hari',
                  'it': 'I messaggi vengono eliminati dopo 30 giorni',
                  'pl': 'Wiadomości są usuwane po 30 dniach',
                  'pt': 'As mensagens são apagadas após 30 dias',
                  'ru': 'Сообщения удаляются через 30 дней',
                  'th': 'ข้อความจะถูกลบหลังจาก 30 วัน',
                  'tr': 'Mesajlar 30 gün sonra silinir',
                  'vi': 'Tin nhắn sẽ bị xóa sau 30 ngày',
                  'kk': 'Хабарламалар 30 күннен кейін жойылады',
                  'km': 'សារត្រូវបានលុបបន្ទាប់ពី 30 ថ្ងៃ',
                  'lo': 'ຂໍ້ຄວາມຈະຖືກລຶບຫຼັງຈາກ 30 ມື້',
                  'mn': 'Мессеж 30 хоногийн дараа устана',
                  'ms': 'Mesej dipadam selepas 30 hari',
                  'my': 'မက်ဆေ့ချ်များကို 30 ရက်အကြာမှာ ဖျက်ပါတယ်',
                  'nl': 'Berichten worden na 30 dagen verwijderd',
                  'uz': 'Xabarlar 30 kundan soʻng oʻchiriladi',
                },
              ),
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkFaint),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              itemCount: head + humans.length + threads.length,
              separatorBuilder: (_, i) => i < head
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(left: 70),
                      child: Divider(height: 1, color: AppColors.lineSoft),
                    ),
              itemBuilder: (context, j) {
                if (j < head) return const HelloRequests();
                final i = j - head;
                return i < humans.length
                    ? _HumanRow(match: humans[i])
                    : _ThreadRow(thread: threads[i - humans.length]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmented() {
    Widget seg(String label, int i) {
      final sel = _seg == i;
      return GestureDetector(
        onTap: () => setState(() => _seg = i),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: sel ? AppColors.ink : AppColors.inkFaint,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 2.4,
                width: sel ? 22 : 0,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          seg(tr('전체', 'All', ja: 'すべて', zh: '全部', tw: '全部'), 0),
          const SizedBox(width: 18),
          seg(tr('사람', 'People', ja: '人', zh: '真人', tw: '真人'), 1),
          const SizedBox(width: 18),
          seg('AI', 2),
        ],
      ),
    );
  }
}

class _HumanRow extends StatelessWidget {
  const _HumanRow({required this.match});
  final PeopleMatch match;

  String get _time {
    if (match.lastAt == 0) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(match.lastAt),
        now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day
        ? '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}'
        : '${d.month}/${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final p = match.person;
    return Tappable(
      scale: 0.99,
      onTap: () => openScreen(context, (_) => PeopleChatScreen(match: match)),
      child: ListenableBuilder(
        // 두 칸일 때 지금 오른쪽에 열린 방을 목록에 표시한다.
        listenable: Listenable.merge([openRoomId, twoPaneNow]),
        builder: (context, child) => DecoratedBox(
          decoration: BoxDecoration(
            color: twoPaneNow.value && openRoomId.value == match.id
                ? AppColors.tealSoft
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Stack(
                children: [
                  PersonPhoto(person: p, size: 52),
                  Positioned(
                    left: -1,
                    bottom: -1,
                    child: LangFlag(lang: p.native, size: 20),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(
                              context,
                            ).textTheme.titleMedium?.copyWith(fontSize: 16),
                          ),
                        ),
                        if (p.verified)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: VerifiedMark(size: 14),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Tag(
                            text: tr(
                              '사람',
                              'Person',
                              ja: '人間',
                              zh: '真人',
                              tw: '真人',
                            ),
                            color: AppColors.coral,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _time,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            match.lastText.isEmpty
                                ? tr(
                                    '서로 인사했어요 — 첫 메시지를 보내 보세요',
                                    'You both said hi — send the first message',
                                    ja: 'お互いにあいさつしました — 最初のメッセージを送ってみましょう',
                                    zh: '你们互相打了招呼 — 发送第一条消息吧',
                                    tw: '你們互相打了招呼 — 傳送第一則訊息吧',
                                  )
                                : '${match.lastMine ? tr('나: ', 'You: ', ja: '自分: ', zh: '我: ', tw: '我: ') : ''}${match.lastText}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.3,
                              color: match.unread > 0
                                  ? AppColors.ink
                                  : AppColors.inkFaint,
                              fontWeight: match.unread > 0
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (match.unread > 0)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.coral,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${match.unread}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThreadRow extends StatelessWidget {
  const _ThreadRow({required this.thread});
  final ChatThread thread;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      scale: 0.99,
      onTap: () => openScreen(
        context,
        (_) => BotRepository.byId(thread.botId) != null
            ? botChatRoom(BotRepository.byId(thread.botId)!)
            : ChatRoom(
                title: thread.name,
                photoSeed: thread.photoSeed,
                isPersona: thread.isPersona,
                partnerNative: thread.nativeLang,
                myTarget: thread.learningLang,
                online: thread.online,
              ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            _avatar(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.name.split(' · ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        thread.time,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkFaint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.last,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            color: thread.unread > 0
                                ? AppColors.ink
                                : AppColors.inkFaint,
                            fontWeight: thread.unread > 0
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (thread.unread > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.coral,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar() {
    return Stack(
      children: [
        if (thread.botId != null)
          BotAvatar(botId: thread.botId!, size: 52)
        else if (thread.isPersona)
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: thread.name.contains('Mia')
                    ? AppColors.brandSunset
                    : thread.name.contains('Daniel')
                    ? const [Color(0xFF5B5BF0), Color(0xFF7A6CF0)]
                    : AppColors.learnGradient,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              thread.name.contains('Daniel')
                  ? Icons.school_rounded
                  : Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          )
        else
          ClipOval(
            child: SmartImage(
              url: Img.person(thread.photoSeed, w: 200, h: 200),
              seed: thread.photoSeed,
              width: 52,
              height: 52,
            ),
          ),
        if (!thread.isPersona)
          Positioned(
            left: -1,
            bottom: -1,
            child: LangFlag(lang: thread.nativeLang, size: 20),
          ),
      ],
    );
  }
}
