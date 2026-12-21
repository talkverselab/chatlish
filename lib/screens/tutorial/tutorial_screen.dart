import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'shot_focus.dart';

import '../../l10n/tr.dart';
import '../../theme/app_colors.dart';
import '../../services/account_service.dart';

/// 처음 사용 방법(2026-12-11 사용자 "처음 사용방법 튜터리얼을 하나 넣자" · "AI 사다리가 제일 중요").
/// 온보딩 직후, 그리고 이미 쓰던 사람은 앱을 열 때 한 번 보이고(`tutorial_seen_v2`), 프로필 > 사용 방법에서 다시 볼 수 있다.
class TutorialScreen extends StatefulWidget {
  /// [firstOnly] = 온보딩 직후에는 첫 장(추천 문장)만 보인다(2026-12-13 — 첫 대화까지 화면 수 줄이기). 프로필 > 사용 방법은 네 장 모두.
  const TutorialScreen({super.key, this.firstOnly = false});
  final bool firstOnly;

  // v2(2026-12-13 사용자 "기능들을 로그인할 때 알려 주고, 기존 가입자도 한 번 더"): 열쇠를 바꿔 이미 본 사람에게도 한 번 더 보인다.
  // 기능 소개 장을 늘려 다시 보여 줄 일이 생기면 숫자를 올린다.
  static const _key = 'tutorial_seen_v2';

  static Future<bool> seen() async => (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  static Future<void> open(BuildContext context, {bool firstOnly = false}) async {
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => TutorialScreen(firstOnly: firstOnly)));
    (await SharedPreferences.getInstance()).setBool(_key, true);
  }

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

/// 21개 화면 언어 글(없는 언어는 영어).
String _t(Map<String, String> m) => m[uiLang] ?? m['en']!;

const _skip = {'ko': '건너뛰기', 'en': 'Skip', 'ja': 'スキップ', 'zh': '跳过', 'tw': '略過', 'ar': 'تخطٍّ', 'de': 'Überspringen', 'el': 'Παράλειψη', 'es': 'Omitir', 'fa': 'رد شدن', 'fil': 'Laktawan', 'fr': 'Passer', 'hi': 'छोड़ें', 'hu': 'Kihagyás', 'id': 'Lewati', 'it': 'Salta', 'pl': 'Pomiń', 'pt': 'Pular', 'ru': 'Пропустить', 'th': 'ข้าม', 'tr': 'Atla', 'vi': 'Bỏ qua', 'kk': 'Өткізу', 'km': 'រំលង', 'lo': 'ຂ້າມ', 'mn': 'Алгасах', 'ms': 'Langkau', 'my': 'ကျော်ရန်', 'nl': 'Overslaan', 'uz': 'Oʻtkazib yuborish'};
const _next = {'ko': '다음', 'en': 'Next', 'ja': '次へ', 'zh': '下一步', 'tw': '下一步', 'ar': 'التالي', 'de': 'Weiter', 'el': 'Επόμενο', 'es': 'Siguiente', 'fa': 'بعدی', 'fil': 'Susunod', 'fr': 'Suivant', 'hi': 'आगे', 'hu': 'Tovább', 'id': 'Lanjut', 'it': 'Avanti', 'pl': 'Dalej', 'pt': 'Próximo', 'ru': 'Далее', 'th': 'ถัดไป', 'tr': 'İleri', 'vi': 'Tiếp', 'kk': 'Келесі', 'km': 'បន្ទាប់', 'lo': 'ຕໍ່ໄປ', 'mn': 'Дараах', 'ms': 'Seterusnya', 'my': 'ရှေ့သို့', 'nl': 'Volgende', 'uz': 'Keyingi'};
const _start = {'ko': '대화 시작하기', 'en': 'Start chatting', 'ja': '会話をはじめる', 'zh': '开始聊天', 'tw': '開始聊天', 'ar': 'ابدأ المحادثة', 'de': 'Loslegen', 'el': 'Ξεκίνα τη συζήτηση', 'es': 'Empezar a chatear', 'fa': 'شروع گفتگو', 'fil': 'Simulan ang chat', 'fr': 'Commencer à discuter', 'hi': 'बातचीत शुरू करें', 'hu': 'Csevegés indítása', 'id': 'Mulai mengobrol', 'it': 'Inizia a chattare', 'pl': 'Zacznij rozmowę', 'pt': 'Começar a conversar', 'ru': 'Начать разговор', 'th': 'เริ่มแชท', 'tr': 'Sohbete başla', 'vi': 'Bắt đầu trò chuyện', 'kk': 'Чатты бастау', 'km': 'ចាប់ផ្ដើមជជែក', 'lo': 'ເລີ່ມແຊັດ', 'mn': 'Чат эхлүүлэх', 'ms': 'Mula bersembang', 'my': 'စတင်ချတ်ရန်', 'nl': 'Start met chatten', 'uz': 'Suhbatni boshlash'};

/// 프로필 줄 이름.
String tutorialRowLabel() => _t(const {'ko': '사용 방법', 'en': 'How to use', 'ja': '使い方', 'zh': '使用方法', 'tw': '使用方法', 'ar': 'طريقة الاستخدام', 'de': 'So funktioniert’s', 'el': 'Οδηγίες χρήσης', 'es': 'Cómo se usa', 'fa': 'راهنمای استفاده', 'fil': 'Paano gamitin', 'fr': 'Mode d’emploi', 'hi': 'कैसे इस्तेमाल करें', 'hu': 'Használat', 'id': 'Cara pakai', 'it': 'Come si usa', 'pl': 'Jak korzystać', 'pt': 'Como usar', 'ru': 'Как пользоваться', 'th': 'วิธีใช้', 'tr': 'Nasıl kullanılır', 'vi': 'Cách sử dụng', 'kk': 'Қолдану жолы', 'km': 'របៀបប្រើ', 'lo': 'ວິທີໃຊ້', 'mn': 'Хэрхэн ашиглах', 'ms': 'Cara guna', 'my': 'အသုံးပြုနည်း', 'nl': 'Zo werkt het', 'uz': 'Qanday foydalaniladi'});

const _core = {'ko': '챗리쉬의 핵심', 'en': 'The heart of Chatlish', 'ja': 'Chatlish の核心', 'zh': 'Chatlish 的核心', 'tw': 'Chatlish 的核心', 'ar': 'قلب Chatlish', 'de': 'Das Herz von Chatlish', 'el': 'Η καρδιά του Chatlish', 'es': 'El corazón de Chatlish', 'fa': 'قلب Chatlish', 'fil': 'Ang puso ng Chatlish', 'fr': 'Le cœur de Chatlish', 'hi': 'Chatlish की जान', 'hu': 'A Chatlish lelke', 'id': 'Inti Chatlish', 'it': 'Il cuore di Chatlish', 'pl': 'Serce Chatlish', 'pt': 'O coração do Chatlish', 'ru': 'Главное в Chatlish', 'th': 'หัวใจของ Chatlish', 'tr': 'Chatlish’in kalbi', 'vi': 'Trái tim của Chatlish', 'kk': 'Chatlish-тің өзегі', 'km': 'បេះដូងរបស់ Chatlish', 'lo': 'ຫົວໃຈຂອງ Chatlish', 'mn': 'Chatlish-ийн гол цөм', 'ms': 'Nadi Chatlish', 'my': 'Chatlish ရဲ့ အနှစ်သာရ', 'nl': 'Het hart van Chatlish', 'uz': 'Chatlish yuragi'};

class _Page {
  const _Page(this.icon, this.title, this.body, {this.ladder = false, this.core = false, this.shot, this.fx = 0.5, this.fy = 0.5});
  final bool core; // "챗리쉬의 핵심" 배지
  /// 그 기능 단추를 돋보기로 보여 줄 화면 그림(assets/tutorial/<ko|en>/<shot>.jpg)과 단추 자리(0~1).
  final String? shot;
  final double fx, fy;
  final IconData icon;
  final Map<String, String> title;
  final Map<String, String> body;
  final bool ladder;
}

const _pages = [
  _Page(Icons.auto_awesome_rounded, {
    'ko': '막히면 ✦ AI 추천 문장', 'en': 'Stuck? Tap ✦ AI for suggestions', 'ja': '詰まったら ✦ AI おすすめの文', 'zh': '卡住了？点 ✦ AI 看推荐句子', 'tw': '卡住了？點 ✦ AI 看推薦句子', 'ar': 'توقفت؟ اضغط ✦ AI لجمل مقترحة', 'de': 'Keine Idee? Tippe auf ✦ AI', 'el': 'Κόλλησες; Πάτα ✦ AI για προτάσεις', 'es': '¿Sin palabras? Toca ✦ AI', 'fa': 'گیر کردی؟ ✦ AI را بزن', 'fil': 'Natigilan? I-tap ang ✦ AI', 'fr': 'Bloqué ? Touche ✦ AI', 'hi': 'अटक गए? ✦ AI टैप करें', 'hu': 'Elakadtál? Koppints a ✦ AI gombra', 'id': 'Buntu? Ketuk ✦ AI', 'it': 'Bloccato? Tocca ✦ AI', 'pl': 'Brak słów? Stuknij ✦ AI', 'pt': 'Travou? Toque em ✦ AI', 'ru': 'Не знаешь, что сказать? Нажми ✦ AI', 'th': 'คิดไม่ออก? แตะ ✦ AI', 'tr': 'Takıldın mı? ✦ AI simgesine dokun', 'vi': 'Bí từ? Nhấn ✦ AI',
    'kk': 'Тосылдыңыз ба? Ұсыныс үшін ✦ AI басыңыз',
    'km': 'ទាល់គំនិត? ចុច ✦ AI ដើម្បីទទួលការណែនាំ',
    'lo': 'ຄິດບໍ່ອອກ? ແຕະ ✦ AI ເບິ່ງປະໂຫຍກແນະນຳ',
    'mn': 'Гацсан уу? ✦ AI дарж санал аваарай',
    'ms': 'Buntu? Ketik ✦ AI untuk cadangan',
    'my': 'စကားထစ်နေလား? ✦ AI နှိပ်ပြီး အကြံပြုချက် ယူပါ',
    'nl': 'Loop je vast? Tik op ✦ AI voor suggesties',
    'uz': 'Tutildingizmi? Tavsiya uchun ✦ AI ni bosing',
  }, {
    'ko': '입력창 옆 ✦ AI 를 누르면 다음에 할 말을 A2·B1·B2 세 단계로 보여 줘요. 마음에 드는 문장을 누르면 입력창에 들어가요. 한 단계 위 문장을 따라 쓰면 실력이 쑥 늘어요.', 'en': 'Tap ✦ AI next to the message box to see your next line at three levels: A2, B1 and B2. Tap one to put it in the box. Try the one a level above yours — that’s how you grow.', 'ja': '入力欄の横の ✦ AI を押すと、次に言うことを A2・B1・B2 の3段階で表示。気に入った文を押すと入力欄に入ります。ひとつ上のレベルの文をまねると、ぐんと伸びます。', 'zh': '点输入框旁的 ✦ AI，下一句话会按 A2·B1·B2 三个级别显示。点一句就会放进输入框。试着用比你高一级的句子，进步最快。', 'tw': '點輸入框旁的 ✦ AI，下一句話會按 A2·B1·B2 三個等級顯示。點一句就會放進輸入框。試著用比你高一級的句子，進步最快。', 'ar': 'اضغط ✦ AI بجانب خانة الكتابة لترى جملتك التالية بثلاثة مستويات: A2 وB1 وB2. اضغط على إحداها لتضعها في الخانة. جرّب جملة أعلى من مستواك بدرجة لتتقدّم.', 'de': 'Tippe auf ✦ AI neben dem Eingabefeld und sieh deinen nächsten Satz in drei Stufen: A2, B1 und B2. Tippe einen an, um ihn einzufügen. Nimm den eine Stufe über deinem Niveau – so wirst du besser.', 'el': 'Πάτα ✦ AI δίπλα στο πεδίο μηνύματος για να δεις την επόμενη φράση σε τρία επίπεδα: A2, B1 και B2. Πάτα μία για να μπει στο πεδίο. Δοκίμασε αυτή ένα επίπεδο πάνω από σένα.', 'es': 'Toca ✦ AI junto al cuadro de texto y verás tu siguiente frase en tres niveles: A2, B1 y B2. Toca una para ponerla en el cuadro. Prueba la de un nivel más alto que el tuyo: así se avanza.', 'fa': '✦ AI کنار کادر پیام را بزن تا جملهٔ بعدی‌ات را در سه سطح A2 و B1 و B2 ببینی. روی یکی بزن تا در کادر بنشیند. جملهٔ یک سطح بالاتر را امتحان کن تا پیشرفت کنی.', 'fil': 'I-tap ang ✦ AI sa tabi ng message box para makita ang susunod mong sasabihin sa tatlong level: A2, B1 at B2. I-tap ang isa para ilagay sa box. Subukan ang isang level na mas mataas sa iyo.', 'fr': 'Touche ✦ AI à côté du champ de message pour voir ta prochaine phrase en trois niveaux : A2, B1 et B2. Touche-en une pour l’insérer. Essaie celle d’un niveau au-dessus du tien : c’est comme ça qu’on progresse.', 'hi': 'मैसेज बॉक्स के पास ✦ AI दबाएँ और अगला वाक्य तीन लेवल में देखें: A2, B1 और B2। किसी एक को दबाकर बॉक्स में डालें। अपने से एक लेवल ऊपर वाला आज़माएँ — ऐसे ही आगे बढ़ते हैं।', 'hu': 'Koppints az üzenetmező melletti ✦ AI gombra, és lásd a következő mondatodat három szinten: A2, B1 és B2. Koppints egyre, és bekerül a mezőbe. Próbáld a nálad eggyel magasabb szintűt.', 'id': 'Ketuk ✦ AI di samping kotak pesan untuk melihat kalimat berikutnya dalam tiga level: A2, B1, dan B2. Ketuk salah satunya untuk memasukkannya ke kotak. Coba yang satu level di atasmu.', 'it': 'Tocca ✦ AI accanto alla casella di testo per vedere la tua prossima frase in tre livelli: A2, B1 e B2. Toccane una per inserirla. Prova quella di un livello sopra il tuo: è così che si cresce.', 'pl': 'Stuknij ✦ AI obok pola wiadomości, a zobaczysz kolejne zdanie na trzech poziomach: A2, B1 i B2. Stuknij jedno, aby wstawić je do pola. Spróbuj zdania o poziom wyżej niż twój.', 'pt': 'Toque em ✦ AI ao lado da caixa de mensagem para ver sua próxima frase em três níveis: A2, B1 e B2. Toque em uma para colocá-la na caixa. Tente a de um nível acima do seu — é assim que se evolui.', 'ru': 'Нажми ✦ AI рядом с полем ввода — увидишь следующую фразу на трёх уровнях: A2, B1 и B2. Нажми на одну, чтобы вставить её. Пробуй фразу на уровень выше своего — так ты растёшь.', 'th': 'แตะ ✦ AI ข้างช่องพิมพ์ แล้วดูประโยคถัดไปสามระดับ: A2, B1 และ B2 แตะประโยคที่ชอบเพื่อใส่ในช่องพิมพ์ ลองใช้ประโยคที่สูงกว่าระดับคุณหนึ่งขั้น', 'tr': 'Mesaj kutusunun yanındaki ✦ AI simgesine dokun; sıradaki cümleni üç seviyede gör: A2, B1 ve B2. Birine dokununca kutuya girer. Kendi seviyenin bir üstündekini dene.', 'vi': 'Nhấn ✦ AI cạnh ô nhập để xem câu tiếp theo ở ba trình độ: A2, B1 và B2. Nhấn một câu để đưa vào ô nhập. Hãy thử câu cao hơn trình độ của bạn một bậc.',
    'kk': 'Хабарлама өрісінің жанындағы ✦ AI белгісін басып, келесі айтар сөзіңізді үш деңгейде көріңіз: A2, B1 және B2. Біреуін бассаңыз, ол өріске түседі. Өзіңізден бір деңгей жоғарысын байқап көріңіз — осылай өсесіз.',
    'km': 'ចុច ✦ AI ជាប់ប្រអប់សារ ដើម្បីមើលប្រយោគបន្ទាប់របស់អ្នកជាបីកម្រិត៖ A2, B1 និង B2។ ចុចលើមួយដើម្បីដាក់វាក្នុងប្រអប់។ សាកមួយដែលខ្ពស់ជាងអ្នកមួយកម្រិត — នោះជារបៀបដែលអ្នករីកចម្រើន។',
    'lo': 'ແຕະ ✦ AI ຂ້າງຊ່ອງພິມຂໍ້ຄວາມ ເພື່ອເບິ່ງປະໂຫຍກຕໍ່ໄປຂອງທ່ານໃນສາມລະດັບ: A2, B1 ແລະ B2 ແຕະປະໂຫຍກທີ່ມັກເພື່ອໃສ່ໃນຊ່ອງພິມ ລອງໃຊ້ປະໂຫຍກທີ່ສູງກວ່າລະດັບຂອງທ່ານໜຶ່ງຂັ້ນ — ນັ້ນຄືວິທີທີ່ເຮັດໃຫ້ເກັ່ງຂຶ້ນ',
    'mn': 'Мессеж бичих талбарын хажуух ✦ AI дээр дарвал дараагийн хэлэх үгээ A2, B1, B2 гэсэн гурван түвшинд харна. Нэгийг нь дарвал талбарт орно. Өөрөөсөө нэг түвшин дээгүүрхийг туршаарай — ингэж л ахидаг.',
    'ms': 'Ketik ✦ AI di sebelah kotak mesej untuk melihat ayat anda yang seterusnya pada tiga tahap: A2, B1 dan B2. Ketik satu untuk memasukkannya ke dalam kotak. Cuba ayat setahap di atas anda — begitulah anda berkembang.',
    'my': 'မက်ဆေ့ချ်အကွက်ဘေးက ✦ AI ကို နှိပ်ရင် နောက်ပြောရမယ့်စကားကို A2၊ B1 နဲ့ B2 အဆင့်သုံးဆင့်နဲ့ ပြပေးပါတယ်။ တစ်ခုကို နှိပ်ရင် အကွက်ထဲ ရောက်သွားပါမယ်။ သင့်အဆင့်ထက် တစ်ဆင့်မြင့်တာကို စမ်းသုံးကြည့်ပါ — ဒါက တိုးတက်နည်းပါပဲ။',
    'nl': 'Tik op ✦ AI naast het berichtveld om je volgende zin op drie niveaus te zien: A2, B1 en B2. Tik op een zin om die in het veld te zetten. Probeer de zin één niveau boven het jouwe — zo groei je.',
    'uz': 'Xabar maydoni yonidagi ✦ AI ni bossangiz, keyingi gapingiz uch darajada koʻrinadi: A2, B1 va B2. Birini bossangiz, u maydonga tushadi. Oʻzingizdan bir daraja yuqorisini sinab koʻring — shunday oʻsasiz.',
  }, ladder: true, shot: 'chat', fx: 0.795, fy: 0.932),
  _Page(Icons.mode_comment_rounded, {
    'ko': '기다리는 동안 AI와 연습', 'en': 'Practice with AI while you wait', 'ja': '待っているあいだはAIと練習', 'zh': '等回复时，和 AI 练习', 'tw': '等回覆時，和 AI 練習', 'ar': 'تحدّث مع صديق AI', 'de': 'Chatte mit einem AI-Freund', 'el': 'Μίλα με έναν AI φίλο', 'es': 'Chatea con un amigo AI', 'fa': 'با یک دوست AI گفتگو کن', 'fil': 'Makipag-chat sa AI friend', 'fr': 'Discute avec un ami AI', 'hi': 'AI दोस्त से बात करें', 'hu': 'Csevegj egy AI baráttal', 'id': 'Ngobrol dengan teman AI', 'it': 'Chatta con un amico AI', 'pl': 'Rozmawiaj z przyjacielem AI', 'pt': 'Converse com um amigo AI', 'ru': 'Общайся с AI-другом', 'th': 'แชทกับเพื่อน AI', 'tr': 'Bir AI arkadaşla sohbet et', 'vi': 'Trò chuyện với bạn AI',
    'kk': 'AI доспен сөйлесіңіз',
    'km': 'ជជែកជាមួយមិត្ត AI',
    'lo': 'ແຊັດກັບໝູ່ AI',
    'mn': 'AI найзтай чатлаарай',
    'ms': 'Sembang dengan kawan AI',
    'my': 'AI သူငယ်ချင်းနဲ့ ချတ်ပါ',
    'nl': 'Chat met een AI-vriend',
    'uz': 'AI doʻst bilan suhbatlashing',
  }, {
    'ko': '언어 친구의 답을 기다리는 동안 AI 연습 상대에게 편하게 말을 걸어 보세요. 틀려도 괜찮아요.', 'en': 'While you wait for your partners to reply, say something to an AI practice partner. Mistakes are fine.', 'ja': '学んでいる言語で気軽に話しかけてみましょう。間違えても大丈夫。', 'zh': '用你在学的语言随便聊聊吧，说错也没关系。', 'tw': '用你在學的語言隨便聊聊吧，說錯也沒關係。', 'ar': 'قل أي شيء باللغة التي تتعلمها. لا بأس بالأخطاء.', 'de': 'Schreib einfach etwas in der Sprache, die du lernst. Fehler sind okay.', 'el': 'Γράψε κάτι στη γλώσσα που μαθαίνεις. Τα λάθη επιτρέπονται.', 'es': 'Escribe lo que quieras en el idioma que aprendes. Equivocarse está bien.', 'fa': 'به زبانی که یاد می‌گیری چیزی بگو. اشتباه کردن اشکالی ندارد.', 'fil': 'Magsabi lang ng kahit ano sa wikang pinag-aaralan mo. Ayos lang magkamali.', 'fr': 'Dis simplement quelque chose dans la langue que tu apprends. Les erreurs, ce n’est pas grave.', 'hi': 'जो भाषा सीख रहे हैं, उसमें कुछ भी कहिए। गलतियाँ चलेंगी।', 'hu': 'Írj bármit a tanult nyelven. A hiba nem gond.', 'id': 'Katakan apa saja dalam bahasa yang kamu pelajari. Salah itu wajar.', 'it': 'Scrivi qualcosa nella lingua che studi. Sbagliare va bene.', 'pl': 'Napisz cokolwiek w języku, którego się uczysz. Błędy są w porządku.', 'pt': 'Diga qualquer coisa no idioma que você está aprendendo. Errar faz parte.', 'ru': 'Просто напиши что-нибудь на изучаемом языке. Ошибаться можно.', 'th': 'พิมพ์อะไรก็ได้เป็นภาษาที่กำลังเรียน ผิดก็ไม่เป็นไร', 'tr': 'Öğrendiğin dilde bir şey yaz. Hata yapmak sorun değil.', 'vi': 'Cứ nói gì đó bằng ngôn ngữ bạn đang học. Sai cũng không sao.',
    'kk': 'Үйреніп жатқан тіліңізде жай бірдеңе айтыңыз. Қателессеңіз де оқасы жоқ.',
    'km': 'គ្រាន់តែនិយាយអ្វីមួយជាភាសាដែលអ្នកកំពុងរៀន។ ខុសក៏មិនអីដែរ។',
    'lo': 'ເວົ້າຫຍັງກໍໄດ້ເປັນພາສາທີ່ທ່ານກຳລັງຮຽນ ຜິດກໍບໍ່ເປັນຫຍັງ',
    'mn': 'Сурч буй хэлээрээ зүгээр л нэг юм хэлээрэй. Алдсан ч зүгээр.',
    'ms': 'Cakap sahaja apa-apa dalam bahasa yang anda pelajari. Tersilap pun tidak mengapa.',
    'my': 'သင်ယူနေတဲ့ ဘာသာစကားနဲ့ တစ်ခုခု ပြောလိုက်ပါ။ မှားလည်း ရပါတယ်။',
    'nl': 'Zeg gewoon iets in de taal die je leert. Fouten maken mag.',
    'uz': 'Oʻrganayotgan tilingizda shunchaki biror narsa deng. Xato qilsangiz ham hechqisi yoʻq.',
  }, shot: 'friend', fx: 0.5, fy: 0.92),
  _Page(Icons.translate_rounded, {
    'ko': '번역과 음성', 'en': 'Translation and voice', 'ja': '翻訳と音声', 'zh': '翻译和语音', 'tw': '翻譯和語音', 'ar': 'الترجمة والصوت', 'de': 'Übersetzung und Sprache', 'el': 'Μετάφραση και φωνή', 'es': 'Traducción y voz', 'fa': 'ترجمه و صدا', 'fil': 'Pagsasalin at boses', 'fr': 'Traduction et voix', 'hi': 'अनुवाद और आवाज़', 'hu': 'Fordítás és hang', 'id': 'Terjemahan dan suara', 'it': 'Traduzione e voce', 'pl': 'Tłumaczenie i głos', 'pt': 'Tradução e voz', 'ru': 'Перевод и голос', 'th': 'แปลและเสียง', 'tr': 'Çeviri ve ses', 'vi': 'Dịch và giọng nói',
    'kk': 'Аударма және дауыс',
    'km': 'ការបកប្រែ និងសំឡេង',
    'lo': 'ການແປ ແລະ ສຽງ',
    'mn': 'Орчуулга ба дуу хоолой',
    'ms': 'Terjemahan dan suara',
    'my': 'ဘာသာပြန်နဲ့ အသံ',
    'nl': 'Vertaling en spraak',
    'uz': 'Tarjima va ovoz',
  }, {
    'ko': '말풍선 아래 "번역 보기"로 뜻을 확인하세요. 마이크로 말하면 글로 옮겨 주고, 모국어로 말해도 배우는 언어로 바꿔 줘요.', 'en': 'Tap “Translate” under a message to see what it means. Speak into the mic and it becomes text — even in your own language, it’s turned into the one you’re learning.', 'ja': '吹き出しの下の「翻訳」で意味を確認。マイクで話すと文字にしてくれて、母語で話しても学んでいる言語に変えてくれます。', 'zh': '点消息下方的“翻译”查看意思。对着麦克风说话会转成文字，用母语说也会帮你换成正在学的语言。', 'tw': '點訊息下方的「翻譯」查看意思。對著麥克風說話會轉成文字，用母語說也會幫你換成正在學的語言。', 'ar': 'اضغط «ترجمة» أسفل الرسالة لتعرف معناها. تحدّث في الميكروفون فيتحوّل كلامك إلى نص، وحتى لو تكلمت بلغتك يُحوَّل إلى اللغة التي تتعلمها.', 'de': 'Tippe unter einer Nachricht auf „Übersetzen“. Sprich ins Mikro, dann wird Text daraus – sogar in deiner Muttersprache wird es in die Lernsprache übertragen.', 'el': 'Πάτα «Μετάφραση» κάτω από ένα μήνυμα. Μίλα στο μικρόφωνο και γίνεται κείμενο — ακόμη και στη μητρική σου, μεταφέρεται στη γλώσσα που μαθαίνεις.', 'es': 'Toca «Traducir» bajo un mensaje para ver qué significa. Habla al micrófono y se convierte en texto; aunque hables en tu idioma, se pasa al que aprendes.', 'fa': 'زیر پیام «ترجمه» را بزن تا معنایش را ببینی. در میکروفون حرف بزن تا متن شود؛ حتی اگر به زبان خودت بگویی، به زبانی که یاد می‌گیری برگردانده می‌شود.', 'fil': 'I-tap ang “Isalin” sa ilalim ng mensahe. Magsalita sa mic at magiging text ito — kahit sariling wika mo, isasalin ito sa wikang pinag-aaralan mo.', 'fr': 'Touche « Traduire » sous un message pour en voir le sens. Parle dans le micro, ça devient du texte — même dans ta langue, c’est mis dans celle que tu apprends.', 'hi': 'संदेश के नीचे “अनुवाद” दबाकर मतलब देखें। माइक में बोलें, वह टेक्स्ट बन जाएगा — अपनी भाषा में बोलें तो भी सीखी जा रही भाषा में बदल जाएगा।', 'hu': 'Koppints az üzenet alatti „Fordítás” gombra. Beszélj a mikrofonba, és szöveg lesz belőle – anyanyelveden is, a tanult nyelvre fordítva.', 'id': 'Ketuk “Terjemahkan” di bawah pesan untuk melihat artinya. Bicara ke mikrofon dan jadi teks — meski dalam bahasamu sendiri, akan diubah ke bahasa yang kamu pelajari.', 'it': 'Tocca «Traduci» sotto un messaggio per capirne il senso. Parla al microfono e diventa testo — anche nella tua lingua, viene portato in quella che studi.', 'pl': 'Stuknij „Tłumacz” pod wiadomością. Mów do mikrofonu, a powstanie tekst — nawet po polsku zostanie przełożony na język, którego się uczysz.', 'pt': 'Toque em “Traduzir” embaixo de uma mensagem para ver o sentido. Fale no microfone e vira texto — mesmo no seu idioma, ele é passado para o que você aprende.', 'ru': 'Нажми «Перевод» под сообщением, чтобы понять смысл. Говори в микрофон — получится текст, а если скажешь на родном языке, он переведётся на изучаемый.', 'th': 'แตะ “แปล” ใต้ข้อความเพื่อดูความหมาย พูดใส่ไมค์แล้วจะกลายเป็นข้อความ แม้พูดภาษาตัวเองก็จะแปลเป็นภาษาที่กำลังเรียน', 'tr': 'Anlamını görmek için mesajın altındaki “Çevir”e dokun. Mikrofona konuş, yazıya dönüşsün — kendi dilinde konuşsan bile öğrendiğin dile çevrilir.', 'vi': 'Nhấn “Dịch” dưới tin nhắn để xem nghĩa. Nói vào micro sẽ thành chữ — kể cả nói tiếng mẹ đẻ cũng được chuyển sang ngôn ngữ bạn học.',
    'kk': 'Мағынасын көру үшін хабарлама астындағы «Аударманы көрсету» түймесін басыңыз. Микрофонға сөйлесеңіз, сөзіңіз мәтінге айналады — өз тіліңізде айтсаңыз да, үйреніп жатқан тіліңізге аударылады.',
    'km': 'ចុច “បកប្រែ” ក្រោមសារ ដើម្បីមើលអត្ថន័យ។ និយាយចូលមីក្រូហ្វូន វានឹងក្លាយជាអក្សរ — សូម្បីនិយាយជាភាសារបស់អ្នកផ្ទាល់ ក៏វាប្ដូរទៅជាភាសាដែលអ្នកកំពុងរៀនដែរ។',
    'lo': 'ແຕະ “ສະແດງຄຳແປ” ຢູ່ກ້ອງຂໍ້ຄວາມເພື່ອເບິ່ງຄວາມໝາຍ ເວົ້າໃສ່ໄມ ແລ້ວຈະກາຍເປັນຂໍ້ຄວາມ — ເຖິງຈະເວົ້າພາສາຂອງທ່ານເອງ ກໍຈະຖືກປ່ຽນເປັນພາສາທີ່ທ່ານກຳລັງຮຽນ',
    'mn': 'Мессежийн доорх «Орчуулгыг харах» дээр дарж утгыг нь хараарай. Микрофон руу ярихад бичвэр болно — төрөлх хэлээрээ ярьсан ч сурч буй хэл рүү тань хөрвүүлнэ.',
    'ms': 'Ketik “Terjemah” di bawah mesej untuk melihat maksudnya. Bercakap ke mikrofon dan ia menjadi teks — walaupun dalam bahasa anda sendiri, ia ditukar kepada bahasa yang anda pelajari.',
    'my': 'မက်ဆေ့ချ်အောက်က “ဘာသာပြန် ပြရန်” ကိုနှိပ်ပြီး အဓိပ္ပာယ်ကို ကြည့်ပါ။ မိုက်ထဲ ပြောလိုက်ရင် စာသားဖြစ်သွားပါတယ် — သင့်မိခင်ဘာသာစကားနဲ့ ပြောရင်တောင် သင်ယူနေတဲ့ ဘာသာစကားအဖြစ် ပြောင်းပေးပါတယ်။',
    'nl': 'Tik onder een bericht op “Vertaling tonen” om te zien wat het betekent. Spreek in de microfoon en het wordt tekst — zelfs als je je eigen taal spreekt, wordt het omgezet naar de taal die je leert.',
    'uz': 'Maʼnosini koʻrish uchun xabar ostidagi “Tarjimani koʻrsatish” tugmasini bosing. Mikrofonga gapirsangiz, matnga aylanadi — oʻz tilingizda gapirsangiz ham, oʻrganayotgan tilingizga oʻgiriladi.',
  }, shot: 'translate', fx: 0.19, fy: 0.343),
  _Page(Icons.insights_rounded, {
    'ko': '학습 리포트', 'en': 'Learning reports', 'ja': '学習レポート', 'zh': '学习报告', 'tw': '學習報告', 'ar': 'تقارير التعلّم', 'de': 'Lernberichte', 'el': 'Αναφορές μάθησης', 'es': 'Informes de aprendizaje', 'fa': 'گزارش یادگیری', 'fil': 'Mga ulat sa pag-aaral', 'fr': 'Rapports d’apprentissage', 'hi': 'लर्निंग रिपोर्ट', 'hu': 'Tanulási jelentések', 'id': 'Laporan belajar', 'it': 'Report di apprendimento', 'pl': 'Raporty z nauki', 'pt': 'Relatórios de aprendizado', 'ru': 'Отчёты об обучении', 'th': 'รายงานการเรียน', 'tr': 'Öğrenme raporları', 'vi': 'Báo cáo học tập',
    'kk': 'Оқу есептері',
    'km': 'របាយការណ៍សិក្សា',
    'lo': 'ລາຍງານການຮຽນ',
    'mn': 'Сургалтын тайлан',
    'ms': 'Laporan pembelajaran',
    'my': 'သင်ယူမှု အစီရင်ခံစာများ',
    'nl': 'Leerrapporten',
    'uz': 'Oʻquv hisobotlari',
  }, {
    'ko': '직접 쓴 문장이 10개 모이면 리포트를 만들 수 있어요. 고칠 점, 약한 부분, 다음에 연습할 것을 알려 줘요. AI 코치와의 수업은 AI 연습 탭에서.', 'en': 'Once you’ve written 10 sentences, make a report: corrections, weak spots and what to practise next. Lessons with an AI coach are in the AI practice tab.', 'ja': '自分で書いた文が10個たまるとレポートを作れます。直す点、苦手なところ、次に練習することを教えてくれます。AIコーチとのレッスンはAI練習タブで。', 'zh': '自己写满 10 句就能生成报告：要改的地方、薄弱点和下一步练习。和 AI 教练上课在 AI 练习页。', 'tw': '自己寫滿 10 句就能產生報告：要改的地方、弱點和下一步練習。和 AI 教練上課在 AI 練習頁。', 'ar': 'بعد كتابة 10 جمل يمكنك إنشاء تقرير: تصحيحات ونقاط ضعف وما تتدرّب عليه بعد ذلك. دروس المدرّب في تبويب التعلّم.', 'de': 'Sobald du 10 Sätze geschrieben hast, kannst du einen Bericht erstellen: Korrekturen, Schwächen und was du als Nächstes übst. Coach-Lektionen findest du im Tab „Lernen“.', 'el': 'Όταν γράψεις 10 προτάσεις, φτιάξε αναφορά: διορθώσεις, αδύναμα σημεία και τι να εξασκήσεις μετά. Τα μαθήματα με προπονητή είναι στην καρτέλα Μάθηση.', 'es': 'Cuando escribas 10 frases, crea un informe: correcciones, puntos débiles y qué practicar. Las clases con un coach están en la pestaña Aprender.', 'fa': 'وقتی ۱۰ جمله نوشتی، گزارش بساز: اصلاح‌ها، نقاط ضعف و تمرین بعدی. کلاس با مربی در زبانهٔ یادگیری است.', 'fil': 'Kapag nakasulat ka na ng 10 pangungusap, gumawa ng ulat: mga pagwawasto, mahihinang bahagi at susunod na sasanayin. Nasa Learn tab ang mga leksyon kasama ang coach.', 'fr': 'Après 10 phrases écrites, crée un rapport : corrections, points faibles et quoi travailler ensuite. Les cours avec un coach sont dans l’onglet Apprendre.', 'hi': '10 वाक्य लिख लेने पर रिपोर्ट बनाइए: सुधार, कमज़ोरियाँ और आगे क्या अभ्यास करें। कोच के साथ पाठ लर्न टैब में हैं।', 'hu': '10 megírt mondat után jelentést kérhetsz: javítások, gyenge pontok és a következő gyakorlás. Az edzős órák a Tanulás fülön vannak.', 'id': 'Setelah menulis 10 kalimat, buat laporan: koreksi, titik lemah, dan apa yang dilatih berikutnya. Pelajaran dengan coach ada di tab Belajar.', 'it': 'Dopo 10 frasi scritte, crea un report: correzioni, punti deboli e cosa esercitare dopo. Le lezioni con un coach sono nella scheda Impara.', 'pl': 'Po napisaniu 10 zdań stwórz raport: poprawki, słabe strony i co ćwiczyć dalej. Lekcje z trenerem są w karcie Nauka.', 'pt': 'Depois de escrever 10 frases, gere um relatório: correções, pontos fracos e o que praticar a seguir. Aulas com um coach ficam na aba Aprender.', 'ru': 'Когда напишешь 10 фраз, создай отчёт: исправления, слабые места и что тренировать дальше. Уроки с коучем — на вкладке «Учёба».', 'th': 'เมื่อเขียนครบ 10 ประโยค สร้างรายงานได้: จุดที่ต้องแก้ จุดอ่อน และสิ่งที่ควรฝึกต่อ เรียนกับโค้ชได้ที่แท็บเรียน', 'tr': '10 cümle yazınca rapor oluştur: düzeltmeler, zayıf noktalar ve sırada ne çalışacağın. Koçla dersler Öğren sekmesinde.', 'vi': 'Khi viết đủ 10 câu, hãy tạo báo cáo: lỗi cần sửa, điểm yếu và nên luyện gì tiếp. Học với huấn luyện viên ở tab Học.',
    'kk': '10 сөйлем жазған соң есеп жасаңыз: түзетулер, әлсіз тұстар және әрі қарай нені жаттығу керегі. Коучпен сабақтар «Оқу» қойындысында.',
    'km': 'ពេលអ្នកសរសេរបាន 10 ប្រយោគ សូមបង្កើតរបាយការណ៍៖ ការកែ ចំណុចខ្សោយ និងអ្វីត្រូវហាត់បន្ទាប់។ មេរៀនជាមួយគ្រូបង្វឹកមាននៅក្នុងផ្ទាំង "រៀន"។',
    'lo': 'ເມື່ອຂຽນຄົບ 10 ປະໂຫຍກ ສ້າງລາຍງານໄດ້: ຈຸດທີ່ຕ້ອງແກ້, ຈຸດອ່ອນ ແລະ ສິ່ງທີ່ຄວນຝຶກຕໍ່ ຮຽນກັບໂຄ້ຊໄດ້ຢູ່ແຖບຮຽນ',
    'mn': '10 өгүүлбэр бичсэнийхээ дараа тайлан гаргаарай: засвар, сул тал, дараа юуг дадлагажих. Дасгалжуулагчтай хичээл «Сурах» таб дээр бий.',
    'ms': 'Setelah anda menulis 10 ayat, buat laporan: pembetulan, kelemahan dan apa yang perlu dilatih seterusnya. Pelajaran dengan jurulatih ada di tab Belajar.',
    'my': 'ဝါကျ 10 ခု ရေးပြီးရင် အစီရင်ခံစာ ပြုလုပ်ပါ — အမှားပြင်ချက်၊ အားနည်းချက်နဲ့ နောက်ထပ် လေ့ကျင့်ရန်တွေ ပါပါတယ်။ နည်းပြနဲ့ သင်ခန်းစာတွေက “သင်ယူရန်” တက်ဘ်မှာ ရှိပါတယ်။',
    'nl': 'Zodra je 10 zinnen hebt geschreven, kun je een rapport maken: correcties, zwakke punten en wat je hierna oefent. Lessen met een coach vind je op het tabblad Leren.',
    'uz': '10 ta gap yozganingizdan soʻng hisobot yarating: tuzatishlar, zaif joylar va keyin nimani mashq qilish. Murabbiy bilan darslar Oʻrganish boʻlimida.',
  }, shot: 'learn', fx: 0.73, fy: 0.385),
  // 2026-12-13 추가: 발음 연습·AI 친구 찾기·여러 언어(사용자 "우리 기능들을 로그인할 때 알려 줘야").
  _Page(Icons.record_voice_over_rounded, {'ko': '발음 연습', 'en': 'Pronunciation practice', 'ja': '発音練習', 'zh': '发音练习', 'tw': '發音練習', 'ar': 'تمرين النطق', 'de': 'Aussprache üben', 'el': 'Εξάσκηση προφοράς', 'es': 'Práctica de pronunciación', 'fa': 'تمرین تلفظ', 'fil': 'Pagsasanay sa pagbigkas', 'fr': 'Entraînement à la prononciation', 'hi': 'उच्चारण अभ्यास', 'hu': 'Kiejtésgyakorlás', 'id': 'Latihan pelafalan', 'it': 'Pratica di pronuncia', 'pl': 'Ćwiczenie wymowy', 'pt': 'Prática de pronúncia', 'ru': 'Практика произношения', 'th': 'ฝึกออกเสียง', 'tr': 'Telaffuz alıştırması', 'vi': 'Luyện phát âm', 'kk': 'Айтылым жаттығуы', 'km': 'ការហាត់បញ្ចេញសំឡេង', 'lo': 'ຝຶກອອກສຽງ', 'mn': 'Дуудлагын дасгал', 'ms': 'Latihan sebutan', 'my': 'အသံထွက် လေ့ကျင့်ခန်း', 'nl': 'Uitspraakoefeningen', 'uz': 'Talaffuz mashqi'}, {'ko': 'AI 연습 탭의 발음 연습에서 문장을 듣고 따라 말해 보세요. 얼마나 잘 들렸는지 바로 알려 줘요.', 'en': 'Open Pronunciation practice in the AI practice tab, listen to a sentence and say it back. You’ll see right away how clearly it came across.', 'ja': 'AI練習タブの「発音練習」で文を聞いて、まねして言ってみましょう。どれくらいはっきり伝わったか、すぐにわかります。', 'zh': '在 AI 练习页的发音练习中，听一句话并跟着说。马上就能知道你说得有多清楚。', 'tw': '在 AI 練習分頁的發音練習中，聽一句話並跟著說。馬上就能知道你說得有多清楚。', 'ar': 'افتح تمرين النطق في تبويب التعلّم، واستمع إلى جملة ثم كرّرها. سترى فورًا مدى وضوح نطقك.', 'de': 'Öffne im Lernen-Tab das Aussprachetraining, hör dir einen Satz an und sprich ihn nach. Du siehst sofort, wie deutlich er angekommen ist.', 'el': 'Άνοιξε την Εξάσκηση προφοράς στην καρτέλα Μάθηση, άκου μια πρόταση και επανάλαβέ την. Θα δεις αμέσως πόσο καθαρά ακούστηκε.', 'es': 'Abre Práctica de pronunciación en la pestaña Aprender, escucha una frase y repítela. Verás al instante qué tan clara se entendió.', 'fa': 'تمرین تلفظ را در زبانهٔ یادگیری باز کن، جمله‌ای را بشنو و تکرارش کن. فوراً می‌بینی چقدر واضح شنیده شد.', 'fil': 'Buksan ang Pagsasanay sa pagbigkas sa Learn tab, pakinggan ang isang pangungusap at ulitin ito. Makikita mo agad kung gaano ito kalinaw.', 'fr': 'Ouvre l’entraînement à la prononciation dans l’onglet Apprendre, écoute une phrase et répète-la. Tu verras tout de suite si elle a été bien comprise.', 'hi': 'सीखें टैब में उच्चारण अभ्यास खोलें, एक वाक्य सुनें और उसे दोहराएँ। आपको तुरंत पता चलेगा कि वह कितना साफ़ सुनाई दिया।', 'hu': 'Nyisd meg a Tanulás fülön a kiejtésgyakorlást, hallgass meg egy mondatot, és mondd utána. Azonnal látod, mennyire érthetően sikerült.', 'id': 'Buka Latihan pelafalan di tab Belajar, dengarkan sebuah kalimat lalu ucapkan kembali. Kamu langsung tahu seberapa jelas ucapanmu.', 'it': 'Apri Pratica di pronuncia nella scheda Impara, ascolta una frase e ripetila. Vedrai subito quanto è risultata chiara.', 'pl': 'Otwórz Ćwiczenie wymowy w zakładce Nauka, posłuchaj zdania i powtórz je. Od razu zobaczysz, jak wyraźnie zabrzmiało.', 'pt': 'Abra Prática de pronúncia na aba Aprender, ouça uma frase e repita. Você vê na hora o quanto ficou clara.', 'ru': 'Откройте «Практику произношения» на вкладке «Учёба», послушайте фразу и повторите её. Вы сразу увидите, насколько чётко она прозвучала.', 'th': 'เปิดฝึกออกเสียงในแท็บเรียน ฟังประโยคแล้วพูดตาม แล้วคุณจะรู้ทันทีว่าออกเสียงชัดแค่ไหน', 'tr': 'Öğren sekmesinde Telaffuz alıştırmasını aç, bir cümleyi dinle ve tekrar et. Ne kadar net anlaşıldığını hemen görürsün.', 'vi': 'Mở Luyện phát âm trong thẻ Học, nghe một câu rồi nói lại. Bạn sẽ biết ngay mình nói rõ đến mức nào.', 'kk': '«Оқу» қойындысында «Айтылым жаттығуын» ашып, сөйлемді тыңдаңыз да, қайталап айтыңыз. Қаншалықты анық естілгенін бірден көресіз.', 'km': 'បើក "ការហាត់បញ្ចេញសំឡេង" នៅក្នុងផ្ទាំង "រៀន" ស្ដាប់ប្រយោគមួយ ហើយនិយាយតាម។ អ្នកនឹងឃើញភ្លាមៗថាវាច្បាស់ប៉ុណ្ណា។', 'lo': 'ເປີດ ຝຶກອອກສຽງ ຢູ່ແຖບຮຽນ ຟັງປະໂຫຍກໜຶ່ງ ແລ້ວເວົ້າຕາມ ທ່ານຈະຮູ້ທັນທີວ່າອອກສຽງຊັດແຈ້ງປານໃດ', 'mn': '«Сурах» таб дээрх «Дуудлагын дасгал»-ыг нээж, өгүүлбэр сонсоод давтаж хэлээрэй. Хэр тод сонсогдсоныг шууд харна.', 'ms': 'Buka Latihan sebutan di tab Belajar, dengar satu ayat dan ulang semula. Anda akan terus nampak sejelas mana sebutan anda.', 'my': '“သင်ယူရန်” တက်ဘ်မှာ အသံထွက် လေ့ကျင့်ခန်းကို ဖွင့်ပြီး ဝါကျတစ်ခုကို နားထောင်ကာ ပြန်ပြောပါ။ ဘယ်လောက် ပီပီသသ ထွက်လဲဆိုတာ ချက်ချင်း သိရပါမယ်။', 'nl': 'Open Uitspraakoefeningen op het tabblad Leren, luister naar een zin en zeg hem na. Je ziet meteen hoe duidelijk het overkwam.', 'uz': 'Oʻrganish boʻlimida Talaffuz mashqini oching, gapni tinglang va takrorlang. Qanchalik aniq eshitilganini darhol koʻrasiz.'}, shot: 'learn', fx: 0.3, fy: 0.475),
  _Page(Icons.person_search_rounded, {'ko': '나에게 맞는 AI 연습 상대 찾기', 'en': 'Find the right AI practice partner', 'ja': 'ぴったりのAI練習相手を探す', 'zh': '找到适合你的 AI 练习对象', 'tw': '找到適合你的 AI 練習對象', 'ar': 'اعثر على صديق AI المناسب', 'de': 'Den passenden AI-Freund finden', 'el': 'Βρες τον κατάλληλο AI φίλο', 'es': 'Encuentra tu amigo AI ideal', 'fa': 'دوست AI مناسب خودت را پیدا کن', 'fil': 'Hanapin ang tamang AI friend', 'fr': 'Trouve l’ami AI qui te correspond', 'hi': 'अपने लिए सही AI दोस्त खोजें', 'hu': 'Találd meg a hozzád illő AI barátot', 'id': 'Temukan teman AI yang cocok', 'it': 'Trova l’amico AI giusto', 'pl': 'Znajdź odpowiedniego przyjaciela AI', 'pt': 'Encontre o amigo AI ideal', 'ru': 'Найдите подходящего AI-друга', 'th': 'หาเพื่อน AI ที่ใช่สำหรับคุณ', 'tr': 'Sana uygun AI arkadaşı bul', 'vi': 'Tìm bạn AI phù hợp với bạn', 'kk': 'Өзіңізге лайық AI дос табыңыз', 'km': 'រកមិត្ត AI ដែលសាកសមនឹងអ្នក', 'lo': 'ຊອກຫາໝູ່ AI ທີ່ເໝາະກັບທ່ານ', 'mn': 'Өөрт тохирох AI найзаа олоорой', 'ms': 'Cari kawan AI yang sesuai', 'my': 'ကိုက်ညီတဲ့ AI သူငယ်ချင်းကို ရှာပါ', 'nl': 'Vind de AI-vriend die bij je past', 'uz': 'Oʻzingizga mos AI doʻst toping'}, {'ko': '관심사·나라·성격으로 AI 연습 상대를 찾아보세요. 시험 준비와 문법은 AI 코치와의 수업에서 문제를 풀며 배워요.', 'en': 'Search by interest, country or personality to find an AI partner to practice with. For exams and grammar, take a lesson with an AI coach and learn by solving questions.', 'ja': '興味・国・性格でAIの練習相手を探してみましょう。試験対策や文法は、AIコーチとのレッスンで問題を解きながら学べます。', 'zh': '按兴趣、国家或性格寻找聊天对象。备考和语法可以在教练的课程中通过做题来学习。', 'tw': '依興趣、國家或個性尋找聊天對象。準備考試和文法，可以在教練的課程中透過解題來學習。', 'ar': 'ابحث حسب الاهتمامات أو البلد أو الشخصية لتجد من تتحدث معه. وللامتحانات والقواعد، خذ درسًا مع مدرّب وتعلّم بحل الأسئلة.', 'de': 'Such nach Interessen, Land oder Persönlichkeit, um jemanden zum Reden zu finden. Für Prüfungen und Grammatik nimmst du eine Stunde bei einem Coach und lernst durch Aufgaben.', 'el': 'Αναζήτησε με βάση ενδιαφέροντα, χώρα ή προσωπικότητα για να βρεις κάποιον να μιλήσεις. Για εξετάσεις και γραμματική, κάνε μάθημα με έναν coach και μάθε λύνοντας ασκήσεις.', 'es': 'Busca por intereses, país o personalidad para encontrar con quién hablar. Para exámenes y gramática, toma una clase con un coach y aprende resolviendo preguntas.', 'fa': 'بر اساس علاقه، کشور یا شخصیت جست‌وجو کن تا کسی برای گفت‌وگو پیدا کنی. برای آزمون و دستور زبان، با یک مربی کلاس بگذار و با حل سؤال یاد بگیر.', 'fil': 'Maghanap ayon sa interes, bansa o personalidad para makahanap ng makakausap. Para sa exam at grammar, mag-lesson kasama ang isang coach at matuto sa pagsagot ng mga tanong.', 'fr': 'Cherche par centres d’intérêt, pays ou personnalité pour trouver quelqu’un à qui parler. Pour les examens et la grammaire, prends un cours avec un coach et apprends en répondant à des questions.', 'hi': 'रुचि, देश या व्यक्तित्व के आधार पर बात करने के लिए कोई खोजें। परीक्षा और व्याकरण के लिए कोच के साथ पाठ लें और सवाल हल करते हुए सीखें।', 'hu': 'Keress érdeklődés, ország vagy személyiség szerint, hogy legyen kivel beszélgetned. A vizsgákhoz és a nyelvtanhoz vegyél órát egy coachnál, és tanulj feladatok megoldásával.', 'id': 'Cari berdasarkan minat, negara, atau kepribadian untuk menemukan teman bicara. Untuk ujian dan tata bahasa, ikuti pelajaran bersama coach dan belajar sambil menjawab soal.', 'it': 'Cerca per interessi, paese o personalità per trovare qualcuno con cui parlare. Per esami e grammatica, fai una lezione con un coach e impara risolvendo esercizi.', 'pl': 'Szukaj według zainteresowań, kraju lub osobowości, aby znaleźć rozmówcę. Do egzaminów i gramatyki weź lekcję z coachem i ucz się, rozwiązując zadania.', 'pt': 'Pesquise por interesse, país ou personalidade para achar alguém para conversar. Para provas e gramática, faça uma aula com um coach e aprenda resolvendo questões.', 'ru': 'Ищите собеседника по интересам, стране или характеру. Для экзаменов и грамматики занимайтесь с коучем и учитесь, решая задания.', 'th': 'ค้นหาคู่สนทนาตามความสนใจ ประเทศ หรือบุคลิก ส่วนการเตรียมสอบและไวยากรณ์ เรียนกับโค้ชแล้วฝึกทำโจทย์ได้เลย', 'tr': 'Konuşacak birini bulmak için ilgi alanı, ülke veya kişiliğe göre ara. Sınavlar ve dil bilgisi için bir koçla derse gir, soru çözerek öğren.', 'vi': 'Tìm người trò chuyện theo sở thích, quốc gia hoặc tính cách. Với ôn thi và ngữ pháp, hãy học cùng huấn luyện viên và luyện qua các câu hỏi.', 'kk': 'Сөйлесетін адамды қызығушылық, ел немесе мінез бойынша іздеңіз. Емтихан мен грамматика үшін коучпен сабаққа кіріп, сұрақтар шешу арқылы үйреніңіз.', 'km': 'ស្វែងរកតាមចំណាប់អារម្មណ៍ ប្រទេស ឬបុគ្គលិកលក្ខណៈ ដើម្បីរកអ្នកជជែកជាមួយ។ សម្រាប់ការប្រឡង និងវេយ្យាករណ៍ សូមរៀនជាមួយគ្រូបង្វឹក ហើយរៀនតាមរយៈការដោះស្រាយសំណួរ។', 'lo': 'ຊອກຕາມຄວາມສົນໃຈ, ປະເທດ ຫຼື ບຸກຄະລິກ ເພື່ອຫາຄົນລົມນຳ ສຳລັບການສອບເສັງ ແລະ ໄວຍາກອນ ຮຽນກັບໂຄ້ຊ ແລະ ຝຶກໂດຍການແກ້ໂຈດ', 'mn': 'Ярилцах хүнээ сонирхол, улс, зан чанараар хайгаарай. Шалгалт, дүрмийн хувьд дасгалжуулагчтай хичээллэж, асуулт бодож сураарай.', 'ms': 'Cari mengikut minat, negara atau personaliti untuk mencari rakan berbual. Untuk peperiksaan dan tatabahasa, ikuti pelajaran dengan jurulatih dan belajar dengan menjawab soalan.', 'my': 'စကားပြောဖော်ကို စိတ်ဝင်စားမှု၊ နိုင်ငံ ဒါမှမဟုတ် စရိုက်နဲ့ ရှာပါ။ စာမေးပွဲနဲ့ သဒ္ဒါအတွက်တော့ နည်းပြနဲ့ သင်ခန်းစာယူပြီး မေးခွန်းတွေ ဖြေရင်း လေ့လာပါ။', 'nl': 'Zoek op interesse, land of persoonlijkheid om iemand te vinden om mee te praten. Voor examens en grammatica volg je een les bij een coach en leer je door vragen op te lossen.', 'uz': 'Suhbatdosh topish uchun qiziqish, mamlakat yoki xarakter boʻyicha qidiring. Imtihon va grammatika uchun murabbiy bilan darsga kiring va savollar yechib oʻrganing.'}, shot: 'learn', fx: 0.32, fy: 0.163),
  _Page(Icons.language_rounded, {'ko': '여러 언어를 함께', 'en': 'Learn more than one language', 'ja': '複数の言語をいっしょに', 'zh': '同时学习多种语言', 'tw': '同時學習多種語言', 'ar': 'تعلّم أكثر من لغة', 'de': 'Mehrere Sprachen lernen', 'el': 'Μάθε περισσότερες γλώσσες', 'es': 'Aprende varios idiomas', 'fa': 'یادگیری چند زبان', 'fil': 'Mag-aral ng higit sa isang wika', 'fr': 'Apprends plusieurs langues', 'hi': 'एक से ज़्यादा भाषाएँ सीखें', 'hu': 'Tanulj több nyelvet', 'id': 'Belajar lebih dari satu bahasa', 'it': 'Impara più lingue', 'pl': 'Ucz się kilku języków', 'pt': 'Aprenda mais de um idioma', 'ru': 'Учите несколько языков', 'th': 'เรียนหลายภาษาพร้อมกัน', 'tr': 'Birden fazla dil öğren', 'vi': 'Học nhiều ngôn ngữ cùng lúc', 'kk': 'Бірнеше тіл үйреніңіз', 'km': 'រៀនភាសាច្រើនជាងមួយ', 'lo': 'ຮຽນຫຼາຍພາສາພ້ອມກັນ', 'mn': 'Хэд хэдэн хэл сураарай', 'ms': 'Belajar lebih daripada satu bahasa', 'my': 'ဘာသာစကား တစ်ခုထက်ပို သင်ယူပါ', 'nl': 'Leer meer dan één taal', 'uz': 'Bir nechta til oʻrganing'}, {'ko': 'AI 연습 탭 오른쪽 위의 언어 단추에서 배우는 언어를 더하거나 바꿀 수 있어요. 언어마다 수준이 따로 저장돼요.', 'en': 'Use the language button at the top right of the AI practice tab to add or switch the language you’re learning. Your level is kept separately for each one.', 'ja': 'AI練習タブ右上の言語ボタンから、学ぶ言語を追加したり切り替えたりできます。レベルは言語ごとに別々に保存されます。', 'zh': '点击 AI 练习页右上角的语言按钮，可以添加或切换正在学习的语言。每种语言的水平会分别保存。', 'tw': '點 AI 練習分頁右上角的語言按鈕，就能新增或切換正在學的語言。每種語言的程度會分別儲存。', 'ar': 'استخدم زر اللغة أعلى يمين تبويب التعلّم لإضافة اللغة التي تتعلمها أو تغييرها. يُحفظ مستواك لكل لغة على حدة.', 'de': 'Mit der Sprachtaste oben rechts im Lernen-Tab fügst du eine Lernsprache hinzu oder wechselst sie. Dein Niveau wird für jede Sprache separat gespeichert.', 'el': 'Με το κουμπί γλώσσας πάνω δεξιά στην καρτέλα Μάθηση, πρόσθεσε ή άλλαξε τη γλώσσα που μαθαίνεις. Το επίπεδό σου αποθηκεύεται ξεχωριστά για κάθε γλώσσα.', 'es': 'Usa el botón de idioma arriba a la derecha de la pestaña Aprender para añadir o cambiar el idioma que estudias. Tu nivel se guarda por separado para cada uno.', 'fa': 'با دکمهٔ زبان در بالا سمت راست زبانهٔ یادگیری، زبانی را که یاد می‌گیری اضافه یا عوض کن. سطحت برای هر زبان جداگانه ذخیره می‌شود.', 'fil': 'Gamitin ang language button sa kanang itaas ng Learn tab para magdagdag o magpalit ng wikang pinag-aaralan. Hiwalay na nase-save ang level mo sa bawat wika.', 'fr': 'Avec le bouton de langue en haut à droite de l’onglet Apprendre, ajoute ou change la langue que tu apprends. Ton niveau est enregistré séparément pour chacune.', 'hi': 'सीखें टैब के ऊपर दाईं ओर भाषा बटन से सीखी जा रही भाषा जोड़ें या बदलें। हर भाषा के लिए आपका स्तर अलग से सहेजा जाता है।', 'hu': 'A Tanulás fül jobb felső sarkában lévő nyelvgombbal hozzáadhatod vagy válthatod a tanult nyelvet. A szinted minden nyelvnél külön mentődik.', 'id': 'Gunakan tombol bahasa di kanan atas tab Belajar untuk menambah atau mengganti bahasa yang kamu pelajari. Levelmu disimpan terpisah untuk tiap bahasa.', 'it': 'Usa il pulsante della lingua in alto a destra nella scheda Impara per aggiungere o cambiare la lingua che studi. Il tuo livello viene salvato separatamente per ciascuna.', 'pl': 'Przyciskiem języka w prawym górnym rogu zakładki Nauka dodasz lub zmienisz język, którego się uczysz. Twój poziom jest zapisywany osobno dla każdego języka.', 'pt': 'Use o botão de idioma no canto superior direito da aba Aprender para adicionar ou trocar o idioma que você estuda. Seu nível fica salvo separadamente para cada um.', 'ru': 'Кнопкой языка в правом верхнем углу вкладки «Учёба» можно добавить или сменить изучаемый язык. Уровень сохраняется отдельно для каждого языка.', 'th': 'ใช้ปุ่มภาษาที่มุมขวาบนของแท็บเรียนเพื่อเพิ่มหรือเปลี่ยนภาษาที่เรียน ระดับของคุณจะบันทึกแยกกันในแต่ละภาษา', 'tr': 'Öğrendiğin dili eklemek ya da değiştirmek için Öğren sekmesinin sağ üstündeki dil düğmesini kullan. Seviyen her dil için ayrı kaydedilir.', 'vi': 'Dùng nút ngôn ngữ ở góc trên bên phải thẻ Học để thêm hoặc đổi ngôn ngữ đang học. Trình độ của bạn được lưu riêng cho từng ngôn ngữ.', 'kk': '«Оқу» қойындысының оң жақ жоғарғы бұрышындағы тіл түймесі арқылы үйреніп жатқан тіліңізді қосыңыз немесе ауыстырыңыз. Деңгейіңіз әр тіл үшін бөлек сақталады.', 'km': 'ប្រើប៊ូតុងភាសានៅជ្រុងខាងស្ដាំខាងលើនៃផ្ទាំង "រៀន" ដើម្បីបន្ថែម ឬប្ដូរភាសាដែលអ្នកកំពុងរៀន។ កម្រិតរបស់អ្នកត្រូវបានរក្សាទុកដាច់ដោយឡែកសម្រាប់ភាសានីមួយៗ។', 'lo': 'ໃຊ້ປຸ່ມພາສາຢູ່ມຸມຂວາເທິງຂອງແຖບຮຽນ ເພື່ອເພີ່ມ ຫຼື ປ່ຽນພາສາທີ່ທ່ານກຳລັງຮຽນ ລະດັບຂອງທ່ານຈະຖືກເກັບແຍກໄວ້ສຳລັບແຕ່ລະພາສາ', 'mn': '«Сурах» табын баруун дээд буланд байгаа хэлний товчоор сурч буй хэлээ нэмэх эсвэл солиорой. Түвшин тань хэл бүрт тусдаа хадгалагдана.', 'ms': 'Gunakan butang bahasa di penjuru kanan atas tab Belajar untuk menambah atau menukar bahasa yang anda pelajari. Tahap anda disimpan berasingan bagi setiap bahasa.', 'my': '“သင်ယူရန်” တက်ဘ်ရဲ့ ညာဘက်အပေါ်ထောင့်က ဘာသာစကား ခလုတ်နဲ့ သင်ယူနေတဲ့ ဘာသာစကားကို ထည့်ပါ ဒါမှမဟုတ် ပြောင်းပါ။ ဘာသာစကား တစ်ခုချင်းစီအတွက် သင့်အဆင့်ကို သီးခြား သိမ်းထားပါတယ်။', 'nl': 'Gebruik de taalknop rechtsboven op het tabblad Leren om een taal die je leert toe te voegen of te wisselen. Je niveau wordt per taal apart bijgehouden.', 'uz': 'Oʻrganayotgan tilingizni qoʻshish yoki almashtirish uchun Oʻrganish boʻlimining yuqori oʻng burchagidagi til tugmasidan foydalaning. Darajangiz har bir til uchun alohida saqlanadi.'}, shot: 'learn', fx: 0.78, fy: 0.095),
];

// 언어 교환 두 장 — 5개 언어, 나머지는 영어.
const _exchangePages = <_Page>[
  _Page(Icons.people_alt_rounded, {
    'ko': '외국인 친구와 언어 교환',
    'en': 'Language exchange with real people',
    'ja': '世界の友達と言語交換',
    'zh': '和外国朋友语言交换',
    'tw': '和外國朋友語言交換',
  }, {
    'ko': '내가 배우는 언어를 쓰는 사람, 내 언어를 배우는 사람을 찾아 인사하세요. 서로 인사하면 대화방이 열려요.',
    'en': 'Find people who speak the language you learn and are learning yours. Say hello — when they say hello back, a chat opens.',
    'ja': 'あなたが学ぶ言語を話し、あなたの言語を学んでいる人を見つけてあいさつしましょう。お互いにあいさつするとチャットが開きます。',
    'zh': '找到会说你在学的语言、又在学你的语言的人，打个招呼。双方都打招呼后就能开始聊天。',
    'tw': '找到會說你在學的語言、又在學你的語言的人，打個招呼。雙方都打招呼後就能開始聊天。',
  }, core: true, shot: 'exchange', fx: 0.86, fy: 0.36),
  _Page(Icons.edit_note_rounded, {
    'ko': '서로 고쳐 주고, 막히면 ✦ AI',
    'en': 'Correct each other. Stuck? Tap ✦ AI',
    'ja': 'お互いに添削。詰まったら ✦ AI',
    'zh': '互相纠正，卡住就点 ✦ AI',
    'tw': '互相糾正，卡住就點 ✦ AI',
  }, {
    'ko': '상대의 문장을 더 자연스럽게 고쳐 보내 주세요. 할 말이 막히면 ✦ AI 추천이 다음 문장을 써 주고, 말풍선을 누르면 번역돼요.',
    'en': 'Rewrite your partner’s sentence more naturally and send it back. When you are stuck, ✦ AI suggests your next line, and tapping a bubble translates it.',
    'ja': '相手の文をより自然に直して送りましょう。言葉に詰まったら ✦ AI が次の文を提案し、吹き出しをタップすると翻訳されます。',
    'zh': '把对方的句子改得更自然再发回去。不知道说什么时，✦ AI 会推荐下一句；点击气泡即可翻译。',
    'tw': '把對方的句子改得更自然再傳回去。不知道說什麼時，✦ AI 會推薦下一句；點擊對話框即可翻譯。',
  }, shot: 'fix', fx: 0.30, fy: 0.543),
];

class _TutorialScreenState extends State<TutorialScreen> {
  final _pc = PageController();
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    // 언어 교환이 열려 있으면 언어 교환 두 장이 맨 앞(2026-12-20 사용자 "모든 문구 기획안을 일단 언어교류앱으로 바꾼다").
    final all = [if (account.peopleEnabled) ..._exchangePages, ..._pages];
    final pages = widget.firstOnly ? all.sublist(0, 1) : all;
    final last = _i == pages.length - 1;
    return Directionality(
      textDirection: uiRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      key: const ValueKey('tutorial_skip'),
                      onPressed: _close,
                      child: Text(_t(_skip), style: const TextStyle(fontSize: 15, color: AppColors.inkFaint, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pc,
                      itemCount: pages.length,
                      onPageChanged: (i) => setState(() => _i = i),
                      itemBuilder: (_, i) => _page(pages[i]),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (pages.length > 1)
                        for (var i = 0; i < pages.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _i ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _i ? AppColors.coral : AppColors.line,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.teal, AppColors.coral]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextButton(
                          key: const ValueKey('tutorial_next'),
                          onPressed: last ? _close : () => _pc.nextPage(duration: const Duration(milliseconds: 280), curve: Curves.easeOutCubic),
                          child: Text(_t(last ? _start : _next),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(_Page p) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 12),
      child: Column(
        children: [
          const SizedBox(height: 4),
          if (p.shot == null) ...[
            Container(
              width: 92,
              height: 92,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [AppColors.teal, AppColors.coral], begin: Alignment.topLeft, end: Alignment.bottomRight),
              ),
              child: Icon(p.icon, color: Colors.white, size: 46),
            ),
            const SizedBox(height: 26),
          ],
          if (p.core || (p.ladder && !account.peopleEnabled)) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: AppColors.coral.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(_t(_core), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.coral)),
            ),
            const SizedBox(height: 12),
          ],
          Text(_t(p.title), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.25)),
          const SizedBox(height: 14),
          Text(_t(p.body), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.inkSoft, height: 1.45)),
          if (p.shot != null) ...[
            const SizedBox(height: 22),
            // 화면 글은 한국어 화면이면 한국어 그림, 그 밖은 영어 그림.
            ShotFocus(asset: 'assets/tutorial/${uiLang == 'ko' ? 'ko' : 'en'}/${p.shot}.jpg', fx: p.fx, fy: p.fy,
                height: (MediaQuery.sizeOf(context).height * 0.44).clamp(280.0, 460.0)),
          ],
          if (p.ladder) ...[const SizedBox(height: 24), _ladderDemo()],
        ],
      ),
    );
  }

  /// 추천 문장 칸 미리 보기(예시 문장은 영어 — 학습 언어와 무관한 그림).
  Widget _ladderDemo() {
    Widget row(String lv, Color c, String s, {bool next = false}) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: next ? AppColors.tealSoft : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: next ? Border.all(color: AppColors.teal.withValues(alpha: 0.5), width: 1.2) : null,
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: c.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
              child: Text(lv, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(s, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink))),
          ]),
        );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(children: [
        row('A2', AppColors.teal, 'I went to the park.'),
        row('B1', AppColors.tealDeep, 'I spent the afternoon walking in the park.', next: true),
        row('B2', AppColors.purple, 'I ended up wandering around the park all afternoon.'),
      ]),
    );
  }
}
