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
    'ko': '기다리는 동안 AI와 연습', 'en': 'Practice with AI while you wait', 'ja': '待っているあいだはAIと練習', 'zh': '等回复时，和 AI 练习', 'tw': '等回覆時，和 AI 練習', 'ar': 'تدرّب مع AI أثناء الانتظار', 'de': 'Mit AI üben, während du wartest', 'el': 'Εξάσκηση με AI όσο περιμένεις', 'es': 'Practica con AI mientras esperas', 'fa': 'تمرین با AI در زمان انتظار', 'fil': 'Mag-practice sa AI habang naghihintay', 'fr': 'Entraînez-vous avec l’IA en attendant', 'hi': 'इंतज़ार करते हुए AI के साथ अभ्यास', 'hu': 'Gyakorolj az AI-jal, amíg vársz', 'id': 'Latihan dengan AI sambil menunggu', 'it': 'Esercitati con l\'AI mentre aspetti', 'pl': 'Ćwicz z AI, czekając', 'pt': 'Pratique com AI enquanto espera', 'ru': 'Практика с AI, пока вы ждёте', 'th': 'ฝึกกับ AI ระหว่างรอ', 'tr': 'Beklerken AI ile pratik yap', 'vi': 'Luyện với AI trong lúc chờ',
    'kk': 'Күткен кезде AI-мен жаттығыңыз',
    'km': 'ហាត់ជាមួយ AI ពេលរង់ចាំ',
    'lo': 'ຝຶກກັບ AI ລະຫວ່າງລໍຖ້າ',
    'mn': 'Хүлээх зуураа AI-тай дасгал хийх',
    'ms': 'Berlatih dengan AI sambil menunggu',
    'my': 'စောင့်နေစဉ် AI နဲ့ လေ့ကျင့်ပါ',
    'nl': 'Oefen met AI terwijl je wacht',
    'uz': 'Kutayotganda AI bilan mashq qiling',
  }, {
    'ko': '언어 친구의 답을 기다리는 동안 AI 연습 상대에게 편하게 말을 걸어 보세요. 틀려도 괜찮아요.', 'en': 'While you wait for your partners to reply, say something to an AI practice partner. Mistakes are fine.', 'ja': '学んでいる言語で気軽に話しかけてみましょう。間違えても大丈夫。', 'zh': '用你在学的语言随便聊聊吧，说错也没关系。', 'tw': '用你在學的語言隨便聊聊吧，說錯也沒關係。', 'ar': 'أثناء انتظار ردود شركائك، تحدّث مع شريك تدريب AI. لا بأس بالأخطاء.', 'de': 'Während du auf Antworten deiner Partner wartest, schreib einfach einem AI-Übungspartner. Fehler sind okay.', 'el': 'Όσο περιμένεις απάντηση από τους φίλους σου, μίλα σε έναν συνομιλητή AI. Τα λάθη επιτρέπονται.', 'es': 'Mientras esperas la respuesta de tus compañeros, escríbele a un compañero de práctica AI. Equivocarse está bien.', 'fa': 'تا جواب هم‌صحبت‌هایتان برسد، با یک هم‌تمرین AI حرف بزنید. اشتباه کردن اشکالی ندارد.', 'fil': 'Habang hinihintay ang sagot ng partners mo, kausapin ang isang AI practice partner. Ayos lang magkamali.', 'fr': 'En attendant la réponse de vos partenaires, parlez à un partenaire d’entraînement IA. Les erreurs ne sont pas graves.', 'hi': 'पार्टनर के जवाब का इंतज़ार करते हुए किसी AI अभ्यास पार्टनर से बात करें। गलतियाँ चलेंगी।', 'hu': 'Amíg a partnereid válaszára vársz, szólíts meg egy AI-gyakorlópartnert. Nem baj, ha hibázol.', 'id': 'Sambil menunggu balasan partnermu, ajak ngobrol partner latihan AI. Salah juga tidak apa-apa.', 'it': 'Mentre aspetti la risposta dei tuoi partner, scrivi qualcosa a un partner AI. Sbagliare va bene.', 'pl': 'Czekając na odpowiedź partnerów, napisz coś do partnera AI. Błędy są w porządku.', 'pt': 'Enquanto espera seus parceiros responderem, fale com um parceiro de prática AI. Errar faz parte.', 'ru': 'Пока ждёте ответа партнёров, напишите AI-собеседнику. Ошибаться не страшно.', 'th': 'ระหว่างรอคู่ภาษาตอบกลับ ลองคุยกับคู่ฝึก AI ดู พูดผิดก็ไม่เป็นไร', 'tr': 'Partnerlerinin cevabını beklerken bir AI pratik partnerine bir şeyler yaz. Hata yapmak sorun değil.', 'vi': 'Trong lúc chờ bạn trao đổi trả lời, hãy nói gì đó với một bạn luyện tập AI. Sai cũng không sao.',
    'kk': 'Серіктестеріңіз жауап бергенше AI жаттығу серіктесіне бірдеңе жазыңыз. Қателесу — қалыпты жағдай.',
    'km': 'ពេលរង់ចាំដៃគូឆ្លើយតប សូមនិយាយអ្វីមួយទៅកាន់ដៃគូហាត់ AI។ ខុសក៏មិនអីដែរ។',
    'lo': 'ລະຫວ່າງລໍຖ້າຄູ່ພາສາຕອບ ລອງລົມກັບຄູ່ຝຶກ AI ເບິ່ງ. ຜິດກໍບໍ່ເປັນຫຍັງ.',
    'mn': 'Түншүүд тань хариулах хооронд AI дасгалын түншдээ юу ч хамаагүй бичээрэй. Алдаа гаргах нь зүгээр.',
    'ms': 'Sementara menunggu balasan rakan bahasa anda, berbuallah dengan rakan latihan AI. Silap pun tidak mengapa.',
    'my': 'မိတ်ဖက်တွေ ပြန်စာပို့တာကို စောင့်နေစဉ် AI လေ့ကျင့်ဖော်ကို စကားပြောကြည့်ပါ။ မှားလည်း ကိစ္စမရှိပါဘူး။',
    'nl': 'Terwijl je wacht op antwoord van je partners, zeg je gewoon iets tegen een AI-oefenpartner. Fouten maken mag.',
    'uz': 'Hamkorlaringiz javobini kutayotganda AI mashq hamkoriga biror narsa yozing. Xato qilsangiz ham mayli.',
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
    'ko': '직접 쓴 문장이 10개 모이면 리포트를 만들 수 있어요. 고칠 점, 약한 부분, 다음에 연습할 것을 알려 줘요. AI 코치와의 수업은 AI 연습 탭에서.', 'en': 'Once you’ve written 10 sentences, make a report: corrections, weak spots and what to practise next. Lessons with an AI coach are in the AI practice tab.', 'ja': '自分で書いた文が10個たまるとレポートを作れます。直す点、苦手なところ、次に練習することを教えてくれます。AIコーチとのレッスンはAI練習タブで。', 'zh': '自己写满 10 句就能生成报告：要改的地方、薄弱点和下一步练习。和 AI 教练上课在 AI 练习页。', 'tw': '自己寫滿 10 句就能產生報告：要改的地方、弱點和下一步練習。和 AI 教練上課在 AI 練習頁。', 'ar': 'بعد أن تكتب 10 جمل، أنشئ تقريرًا: التصحيحات ونقاط الضعف وما تتدرّب عليه بعد ذلك. دروس مدرّب AI موجودة في تبويب تدريب AI.', 'de': 'Sobald du 10 Sätze geschrieben hast, erstell einen Bericht: Korrekturen, Schwachstellen und was du als Nächstes üben solltest. Unterricht mit einem AI-Coach findest du im Tab AI-Übung.', 'el': 'Μόλις γράψεις 10 προτάσεις, φτιάξε μια αναφορά: διορθώσεις, αδύναμα σημεία και τι να εξασκήσεις μετά. Τα μαθήματα με καθηγητή AI είναι στην καρτέλα Εξάσκηση AI.', 'es': 'Cuando hayas escrito 10 frases, crea un informe: correcciones, puntos débiles y qué practicar después. Las clases con un coach AI están en la pestaña Práctica AI.', 'fa': 'وقتی ۱۰ جمله نوشتید، گزارش بگیرید: اصلاح‌ها، نقاط ضعف و چیزهایی که بعداً باید تمرین کنید. کلاس با مربی AI در زبانهٔ تمرین با AI است.', 'fil': 'Kapag nakasulat ka na ng 10 pangungusap, gumawa ng report: mga pagtatama, kahinaan at susunod na i-practice. Nasa AI practice tab ang lessons kasama ang AI coach.', 'fr': 'Après 10 phrases écrites, créez un rapport : corrections, points faibles et quoi pratiquer ensuite. Les cours avec un coach IA sont dans l’onglet Pratique IA.', 'hi': '10 वाक्य लिखने के बाद रिपोर्ट बनाएँ: सुधार, कमज़ोरियाँ और आगे क्या अभ्यास करें। AI कोच के साथ पाठ AI अभ्यास टैब में हैं।', 'hu': 'Ha már 10 mondatot írtál, készíts jelentést: javítások, gyenge pontok és amit legközelebb gyakorolj. Az AI-coachos órákat az AI-gyakorlás fülön találod.', 'id': 'Setelah menulis 10 kalimat, buat laporan: koreksi, kelemahan, dan apa yang perlu dilatih berikutnya. Kelas dengan coach AI ada di tab Latihan AI.', 'it': 'Dopo 10 frasi scritte, crea un report: correzioni, punti deboli e cosa esercitare dopo. Le lezioni con un coach AI sono nella scheda Pratica AI.', 'pl': 'Gdy napiszesz 10 zdań, utwórz raport: poprawki, słabe punkty i co ćwiczyć dalej. Lekcje z trenerem AI znajdziesz w karcie Ćwicz z AI.', 'pt': 'Depois de escrever 10 frases, gere um relatório: correções, pontos fracos e o que praticar a seguir. As aulas com um coach AI ficam na aba Prática AI.', 'ru': 'Когда напишете 10 предложений, создайте отчёт: исправления, слабые места и что практиковать дальше. Уроки с AI-коучем — во вкладке «AI-практика».', 'th': 'เมื่อเขียนครบ 10 ประโยค สร้างรายงานได้เลย: จุดที่แก้ จุดอ่อน และสิ่งที่ควรฝึกต่อ เรียนกับโค้ช AI ได้ในแท็บฝึกกับ AI', 'tr': '10 cümle yazınca bir rapor oluştur: düzeltmeler, zayıf noktalar ve sırada neyi çalışacağın. AI koçla dersler AI pratiği sekmesinde.', 'vi': 'Khi đã viết đủ 10 câu, hãy tạo báo cáo: lỗi cần sửa, điểm yếu và nội dung nên luyện tiếp. Các buổi học với gia sư AI nằm trong tab Luyện với AI.',
    'kk': '10 сөйлем жазғаннан кейін есеп жасаңыз: түзетулер, әлсіз тұстар және келесі жаттығу. AI коучпен сабақтар AI жаттығу қойындысында.',
    'km': 'ពេលអ្នកសរសេរបាន 10 ប្រយោគ សូមបង្កើតរបាយការណ៍៖ ការកែ ចំណុចខ្សោយ និងអ្វីដែលត្រូវហាត់បន្ទាប់។ មេរៀនជាមួយគ្រូ AI មាននៅក្នុងផ្ទាំង ហាត់ជាមួយ AI។',
    'lo': 'ເມື່ອຂຽນໄດ້ 10 ປະໂຫຍກ ກໍສ້າງລາຍງານໄດ້: ການແກ້ໄຂ, ຈຸດອ່ອນ ແລະ ສິ່ງທີ່ຄວນຝຶກຕໍ່. ບົດຮຽນກັບຄູ AI ຢູ່ໃນແຖບ ຝຶກກັບ AI.',
    'mn': '10 өгүүлбэр бичсэний дараа тайлан гаргаарай: засвар, сул тал, дараа нь юуг дасгалжуулах. AI дасгалжуулагчтай хичээл AI дасгал таб дээр байна.',
    'ms': 'Selepas anda menulis 10 ayat, buat laporan: pembetulan, kelemahan dan apa yang perlu dilatih seterusnya. Kelas dengan jurulatih AI ada dalam tab Latihan AI.',
    'my': 'စာကြောင်း 10 ကြောင်း ရေးပြီးရင် အစီရင်ခံစာ ထုတ်ပါ — ပြင်ချက်များ၊ အားနည်းချက်များနဲ့ နောက်လေ့ကျင့်ရမယ့်အရာ။ AI နည်းပြနဲ့ သင်ခန်းစာတွေက AI လေ့ကျင့် tab ထဲမှာ ရှိပါတယ်။',
    'nl': 'Heb je 10 zinnen geschreven, maak dan een rapport: verbeteringen, zwakke punten en wat je hierna oefent. Lessen met een AI-coach vind je in het tabblad AI-oefening.',
    'uz': '10 ta gap yozganingizdan so‘ng hisobot tuzing: tuzatishlar, zaif tomonlar va keyin nimani mashq qilish kerakligi. AI murabbiy bilan darslar AI mashqi bo‘limida.',
  }, shot: 'learn', fx: 0.73, fy: 0.385),
  // 2026-12-13 추가: 발음 연습·AI 친구 찾기·여러 언어(사용자 "우리 기능들을 로그인할 때 알려 줘야").
  _Page(Icons.record_voice_over_rounded, {'ko': '발음 연습', 'en': 'Pronunciation practice', 'ja': '発音練習', 'zh': '发音练习', 'tw': '發音練習', 'ar': 'تمرين النطق', 'de': 'Aussprache üben', 'el': 'Εξάσκηση προφοράς', 'es': 'Práctica de pronunciación', 'fa': 'تمرین تلفظ', 'fil': 'Pagsasanay sa pagbigkas', 'fr': 'Entraînement à la prononciation', 'hi': 'उच्चारण अभ्यास', 'hu': 'Kiejtésgyakorlás', 'id': 'Latihan pelafalan', 'it': 'Pratica di pronuncia', 'pl': 'Ćwiczenie wymowy', 'pt': 'Prática de pronúncia', 'ru': 'Практика произношения', 'th': 'ฝึกออกเสียง', 'tr': 'Telaffuz alıştırması', 'vi': 'Luyện phát âm', 'kk': 'Айтылым жаттығуы', 'km': 'ការហាត់បញ្ចេញសំឡេង', 'lo': 'ຝຶກອອກສຽງ', 'mn': 'Дуудлагын дасгал', 'ms': 'Latihan sebutan', 'my': 'အသံထွက် လေ့ကျင့်ခန်း', 'nl': 'Uitspraakoefeningen', 'uz': 'Talaffuz mashqi'}, {'ko': 'AI 연습 탭의 발음 연습에서 문장을 듣고 따라 말해 보세요. 얼마나 잘 들렸는지 바로 알려 줘요.', 'en': 'Open Pronunciation practice in the AI practice tab, listen to a sentence and say it back. You’ll see right away how clearly it came across.', 'ja': 'AI練習タブの「発音練習」で文を聞いて、まねして言ってみましょう。どれくらいはっきり伝わったか、すぐにわかります。', 'zh': '在 AI 练习页的发音练习中，听一句话并跟着说。马上就能知道你说得有多清楚。', 'tw': '在 AI 練習分頁的發音練習中，聽一句話並跟著說。馬上就能知道你說得有多清楚。', 'ar': 'افتح تدريب النطق في تبويب تدريب AI، واستمع إلى جملة ثم كرّرها. سترى فورًا مدى وضوحها.', 'de': 'Öffne im Tab AI-Übung die Ausspracheübung, hör dir einen Satz an und sprich ihn nach. Du siehst sofort, wie deutlich er ankam.', 'el': 'Άνοιξε την Εξάσκηση προφοράς στην καρτέλα Εξάσκηση AI, άκου μια πρόταση και επανάλαβέ τη. Θα δεις αμέσως πόσο καθαρά ακούστηκε.', 'es': 'Abre Práctica de pronunciación en la pestaña Práctica AI, escucha una frase y repítela. Verás al instante qué tan claro se entendió.', 'fa': 'در زبانهٔ تمرین با AI، تمرین تلفظ را باز کنید، به جمله گوش دهید و آن را تکرار کنید. فوراً می‌بینید چقدر واضح شنیده شد.', 'fil': 'Buksan ang Pronunciation practice sa AI practice tab, pakinggan ang pangungusap at ulitin ito. Makikita mo agad kung gaano kalinaw ang pagkakasabi mo.', 'fr': 'Ouvrez Prononciation dans l’onglet Pratique IA, écoutez une phrase et répétez-la. Vous verrez tout de suite si elle a été bien comprise.', 'hi': 'AI अभ्यास टैब में उच्चारण अभ्यास खोलें, वाक्य सुनें और दोहराएँ। तुरंत पता चलेगा कि वह कितना साफ़ सुनाई दिया।', 'hu': 'Nyisd meg a Kiejtésgyakorlást az AI-gyakorlás fülön, hallgass meg egy mondatot, és mondd vissza. Azonnal látod, mennyire érthető volt.', 'id': 'Buka Latihan pelafalan di tab Latihan AI, dengarkan kalimat lalu tirukan. Kamu langsung tahu seberapa jelas ucapanmu.', 'it': 'Apri Pratica di pronuncia nella scheda Pratica AI, ascolta una frase e ripetila. Vedrai subito quanto è stata chiara.', 'pl': 'Otwórz Ćwiczenie wymowy w karcie Ćwicz z AI, posłuchaj zdania i je powtórz. Od razu zobaczysz, jak wyraźnie zabrzmiało.', 'pt': 'Abra Prática de pronúncia na aba Prática AI, ouça uma frase e repita. Você vê na hora se ela ficou clara.', 'ru': 'Откройте тренировку произношения во вкладке «AI-практика», послушайте предложение и повторите его. Вы сразу увидите, насколько чётко оно прозвучало.', 'th': 'เปิดการฝึกออกเสียงในแท็บฝึกกับ AI ฟังประโยคแล้วพูดตาม คุณจะรู้ทันทีว่าออกเสียงชัดแค่ไหน', 'tr': 'AI pratiği sekmesinde Telaffuz pratiğini aç, bir cümleyi dinle ve tekrar et. Ne kadar net anlaşıldığını hemen görürsün.', 'vi': 'Mở Luyện phát âm trong tab Luyện với AI, nghe một câu rồi nói lại. Bạn sẽ thấy ngay câu đó được nghe rõ đến mức nào.', 'kk': 'AI жаттығу қойындысындағы Айтылым жаттығуын ашып, сөйлемді тыңдаңыз да, қайталап айтыңыз. Қаншалықты анық естілгенін бірден көресіз.', 'km': 'បើក ហាត់បញ្ចេញសំឡេង ក្នុងផ្ទាំង ហាត់ជាមួយ AI ស្តាប់ប្រយោគ ហើយនិយាយតាម។ អ្នកនឹងឃើញភ្លាមៗថាវាច្បាស់ប៉ុណ្ណា។', 'lo': 'ເປີດ ຝຶກອອກສຽງ ໃນແຖບ ຝຶກກັບ AI, ຟັງປະໂຫຍກ ແລ້ວເວົ້າຕາມ. ເຈົ້າຈະເຫັນທັນທີວ່າຟັງຊັດປານໃດ.', 'mn': 'AI дасгал табын Дуудлагын дасгалыг нээж, өгүүлбэр сонсоод давтан хэлээрэй. Хэр тод сонсогдсоныг шууд харна.', 'ms': 'Buka Latihan sebutan dalam tab Latihan AI, dengar ayat dan sebut semula. Anda akan tahu serta-merta sejelas mana ia didengar.', 'my': 'AI လေ့ကျင့် tab ထဲက အသံထွက်လေ့ကျင့်ခန်းကို ဖွင့်ပြီး စာကြောင်းကို နားထောင်ကာ လိုက်ပြောပါ။ ဘယ်လောက် ရှင်းရှင်းလင်းလင်း ကြားရလဲဆိုတာ ချက်ချင်း သိရပါမယ်။', 'nl': 'Open Uitspraak oefenen in het tabblad AI-oefening, luister naar een zin en zeg hem na. Je ziet meteen hoe duidelijk hij overkwam.', 'uz': 'AI mashqi bo‘limida Talaffuz mashqini oching, gapni tinglang va takrorlang. Qanchalik aniq eshitilganini darhol ko‘rasiz.'}, shot: 'learn', fx: 0.3, fy: 0.475),
  _Page(Icons.person_search_rounded, {'ko': '나에게 맞는 AI 연습 상대 찾기', 'en': 'Find the right AI practice partner', 'ja': 'ぴったりのAI練習相手を探す', 'zh': '找到适合你的 AI 练习对象', 'tw': '找到適合你的 AI 練習對象', 'ar': 'اعثر على شريك تدريب AI المناسب لك', 'de': 'Den passenden AI-Übungspartner finden', 'el': 'Βρες τον κατάλληλο συνομιλητή AI', 'es': 'Encuentra tu compañero de práctica AI ideal', 'fa': 'هم‌تمرین AI مناسب خود را پیدا کنید', 'fil': 'Hanapin ang tamang AI practice partner', 'fr': 'Trouvez le bon partenaire IA', 'hi': 'सही AI अभ्यास पार्टनर खोजें', 'hu': 'Találd meg a hozzád illő AI-partnert', 'id': 'Cari partner latihan AI yang cocok', 'it': 'Trova il partner AI giusto per te', 'pl': 'Znajdź odpowiedniego partnera AI', 'pt': 'Encontre o parceiro de prática AI ideal', 'ru': 'Найдите подходящего AI-собеседника', 'th': 'หาคู่ฝึก AI ที่ใช่สำหรับคุณ', 'tr': 'Sana uygun AI pratik partnerini bul', 'vi': 'Tìm bạn luyện tập AI phù hợp', 'kk': 'Өзіңізге лайық AI жаттығу серіктесін табыңыз', 'km': 'រកដៃគូហាត់ AI ដែលសាកសមនឹងអ្នក', 'lo': 'ຊອກຄູ່ຝຶກ AI ທີ່ເໝາະກັບເຈົ້າ', 'mn': 'Өөрт тохирох AI дасгалын түнш хайх', 'ms': 'Cari rakan latihan AI yang sesuai', 'my': 'ကိုက်ညီတဲ့ AI လေ့ကျင့်ဖော်ကို ရှာပါ', 'nl': 'Vind de juiste AI-oefenpartner', 'uz': 'Sizga mos AI mashq hamkorini toping'}, {'ko': '관심사·나라·성격으로 AI 연습 상대를 찾아보세요. 시험 준비와 문법은 AI 코치와의 수업에서 문제를 풀며 배워요.', 'en': 'Search by interest, country or personality to find an AI partner to practice with. For exams and grammar, take a lesson with an AI coach and learn by solving questions.', 'ja': '興味・国・性格でAIの練習相手を探してみましょう。試験対策や文法は、AIコーチとのレッスンで問題を解きながら学べます。', 'zh': '按兴趣、国家或性格寻找聊天对象。备考和语法可以在教练的课程中通过做题来学习。', 'tw': '依興趣、國家或個性尋找聊天對象。準備考試和文法，可以在教練的課程中透過解題來學習。', 'ar': 'ابحث حسب الاهتمامات أو البلد أو الشخصية لتجد شريك AI تتدرّب معه. وللامتحانات والقواعد، خذ درسًا مع مدرّب AI وتعلّم بحل الأسئلة.', 'de': 'Such nach Interessen, Land oder Persönlichkeit, um einen AI-Partner zum Üben zu finden. Für Prüfungen und Grammatik nimm Unterricht bei einem AI-Coach und lerne durch Aufgaben.', 'el': 'Ψάξε με βάση ενδιαφέροντα, χώρα ή προσωπικότητα για να βρεις συνομιλητή AI για εξάσκηση. Για εξετάσεις και γραμματική, κάνε μάθημα με καθηγητή AI και μάθε λύνοντας ασκήσεις.', 'es': 'Busca por intereses, país o personalidad para encontrar un compañero AI con quien practicar. Para exámenes y gramática, toma una clase con un coach AI y aprende resolviendo ejercicios.', 'fa': 'بر اساس علاقه، کشور یا شخصیت جستجو کنید تا یک هم‌تمرین AI پیدا کنید. برای آزمون و دستور زبان، با مربی AI کلاس بگیرید و با حل سؤال یاد بگیرید.', 'fil': 'Maghanap ayon sa interes, bansa o personalidad para makahanap ng AI partner. Para sa exams at grammar, mag-lesson sa AI coach at matuto habang sumasagot ng tanong.', 'fr': 'Cherchez par centre d’intérêt, pays ou personnalité pour trouver un partenaire IA. Pour les examens et la grammaire, suivez un cours avec un coach IA et apprenez en résolvant des questions.', 'hi': 'रुचि, देश या व्यक्तित्व से खोजकर अभ्यास के लिए AI पार्टनर पाएँ। परीक्षा और व्याकरण के लिए AI कोच से पाठ लें और सवाल हल करते हुए सीखें।', 'hu': 'Keress érdeklődés, ország vagy személyiség szerint egy AI-partnert a gyakorláshoz. Vizsgákhoz és nyelvtanhoz vegyél órát egy AI-coachtól, és tanulj feladatok megoldásával.', 'id': 'Cari berdasarkan minat, negara, atau kepribadian untuk menemukan partner AI. Untuk ujian dan tata bahasa, ikuti kelas dengan coach AI dan belajar sambil menjawab soal.', 'it': 'Cerca per interessi, paese o personalità un partner AI con cui esercitarti. Per esami e grammatica, fai una lezione con un coach AI e impara risolvendo esercizi.', 'pl': 'Szukaj według zainteresowań, kraju lub osobowości, by znaleźć partnera AI do ćwiczeń. Do egzaminów i gramatyki weź lekcję z trenerem AI i ucz się, rozwiązując zadania.', 'pt': 'Busque por interesse, país ou personalidade para achar um parceiro AI para praticar. Para provas e gramática, faça aulas com um coach AI e aprenda resolvendo questões.', 'ru': 'Ищите AI-собеседника по интересам, стране или характеру. Для экзаменов и грамматики берите уроки с AI-коучем и учитесь, решая задания.', 'th': 'ค้นหาคู่ฝึก AI ตามความสนใจ ประเทศ หรือบุคลิก ส่วนการเตรียมสอบและไวยากรณ์ เรียนกับโค้ช AI และเรียนรู้จากการทำโจทย์', 'tr': 'Pratik yapacağın AI partnerini ilgi alanına, ülkeye ya da kişiliğe göre ara. Sınavlar ve dilbilgisi için bir AI koçla ders al, soru çözerek öğren.', 'vi': 'Tìm bạn AI để luyện tập theo sở thích, quốc gia hoặc tính cách. Để ôn thi và học ngữ pháp, hãy học với gia sư AI và học qua việc giải bài.', 'kk': 'Қызығушылық, ел немесе мінез бойынша жаттығатын AI серіктесін іздеңіз. Емтихан мен грамматика үшін AI коучпен сабақ алып, тапсырмалар шешіп үйреніңіз.', 'km': 'ស្វែងរកតាមចំណាប់អារម្មណ៍ ប្រទេស ឬបុគ្គលិកលក្ខណៈ ដើម្បីរកដៃគូ AI សម្រាប់ហាត់។ សម្រាប់ការប្រឡង និងវេយ្យាករណ៍ សូមរៀនជាមួយគ្រូ AI ដោយដោះស្រាយលំហាត់។', 'lo': 'ຊອກຕາມຄວາມສົນໃຈ, ປະເທດ ຫຼື ບຸກຄະລິກ ເພື່ອຫາຄູ່ AI ມາຝຶກນຳ. ສຳລັບການສອບເສັງ ແລະ ໄວຍາກອນ ຮຽນກັບຄູ AI ໂດຍການແກ້ໂຈດ.', 'mn': 'Сонирхол, улс, зан чанараар дасгал хийх AI түнш хайгаарай. Шалгалт, дүрмийн хувьд AI дасгалжуулагчтай хичээл хийж, даалгавар бодож сураарай.', 'ms': 'Cari mengikut minat, negara atau personaliti untuk mencari rakan AI untuk berlatih. Untuk peperiksaan dan tatabahasa, ikuti kelas dengan jurulatih AI dan belajar dengan menjawab soalan.', 'my': 'စိတ်ဝင်စားမှု၊ နိုင်ငံ ဒါမှမဟုတ် ကိုယ်ရည်ကိုယ်သွေးနဲ့ ရှာပြီး အတူလေ့ကျင့်မယ့် AI မိတ်ဖက်ကို ရှာပါ။ စာမေးပွဲနဲ့ သဒ္ဒါအတွက် AI နည်းပြနဲ့ သင်ခန်းစာယူပြီး မေးခွန်းတွေ ဖြေရင်း လေ့လာပါ။', 'nl': 'Zoek op interesse, land of persoonlijkheid naar een AI-partner om mee te oefenen. Voor examens en grammatica neem je les bij een AI-coach en leer je door vragen op te lossen.', 'uz': 'Mashq uchun AI hamkorni qiziqish, mamlakat yoki xarakter bo‘yicha qidiring. Imtihon va grammatika uchun AI murabbiy bilan dars oling va savollar yechib o‘rganing.'}, shot: 'learn', fx: 0.32, fy: 0.163),
  _Page(Icons.language_rounded, {'ko': '여러 언어를 함께', 'en': 'Learn more than one language', 'ja': '複数の言語をいっしょに', 'zh': '同时学习多种语言', 'tw': '同時學習多種語言', 'ar': 'تعلّم أكثر من لغة', 'de': 'Mehrere Sprachen lernen', 'el': 'Μάθε περισσότερες γλώσσες', 'es': 'Aprende varios idiomas', 'fa': 'یادگیری چند زبان', 'fil': 'Mag-aral ng higit sa isang wika', 'fr': 'Apprends plusieurs langues', 'hi': 'एक से ज़्यादा भाषाएँ सीखें', 'hu': 'Tanulj több nyelvet', 'id': 'Belajar lebih dari satu bahasa', 'it': 'Impara più lingue', 'pl': 'Ucz się kilku języków', 'pt': 'Aprenda mais de um idioma', 'ru': 'Учите несколько языков', 'th': 'เรียนหลายภาษาพร้อมกัน', 'tr': 'Birden fazla dil öğren', 'vi': 'Học nhiều ngôn ngữ cùng lúc', 'kk': 'Бірнеше тіл үйреніңіз', 'km': 'រៀនភាសាច្រើនជាងមួយ', 'lo': 'ຮຽນຫຼາຍພາສາພ້ອມກັນ', 'mn': 'Хэд хэдэн хэл сураарай', 'ms': 'Belajar lebih daripada satu bahasa', 'my': 'ဘာသာစကား တစ်ခုထက်ပို သင်ယူပါ', 'nl': 'Leer meer dan één taal', 'uz': 'Bir nechta til oʻrganing'}, {'ko': 'AI 연습 탭 오른쪽 위의 언어 단추에서 배우는 언어를 더하거나 바꿀 수 있어요. 언어마다 수준이 따로 저장돼요.', 'en': 'Use the language button at the top right of the AI practice tab to add or switch the language you’re learning. Your level is kept separately for each one.', 'ja': 'AI練習タブ右上の言語ボタンから、学ぶ言語を追加したり切り替えたりできます。レベルは言語ごとに別々に保存されます。', 'zh': '点击 AI 练习页右上角的语言按钮，可以添加或切换正在学习的语言。每种语言的水平会分别保存。', 'tw': '點 AI 練習分頁右上角的語言按鈕，就能新增或切換正在學的語言。每種語言的程度會分別儲存。', 'ar': 'استخدم زر اللغة في أعلى تبويب تدريب AI لإضافة لغة تتعلمها أو التبديل بين اللغات. يُحفظ مستواك لكل لغة على حدة.', 'de': 'Mit der Sprachtaste oben rechts im Tab AI-Übung kannst du Lernsprachen hinzufügen oder wechseln. Dein Niveau wird für jede Sprache getrennt gespeichert.', 'el': 'Με το κουμπί γλώσσας πάνω δεξιά στην καρτέλα Εξάσκηση AI μπορείς να προσθέσεις ή να αλλάξεις τη γλώσσα που μαθαίνεις. Το επίπεδό σου αποθηκεύεται ξεχωριστά για καθεμία.', 'es': 'Usa el botón de idioma arriba a la derecha de la pestaña Práctica AI para agregar o cambiar el idioma que aprendes. Tu nivel se guarda por separado para cada uno.', 'fa': 'با دکمهٔ زبان در بالای زبانهٔ تمرین با AI، زبانی را که یاد می‌گیرید اضافه یا عوض کنید. سطح شما برای هر زبان جداگانه ذخیره می‌شود.', 'fil': 'Gamitin ang language button sa kanang itaas ng AI practice tab para magdagdag o magpalit ng wikang pinag-aaralan. Hiwalay na naka-save ang level mo sa bawat wika.', 'fr': 'Utilisez le bouton de langue en haut à droite de l’onglet Pratique IA pour ajouter ou changer de langue. Votre niveau est enregistré séparément pour chacune.', 'hi': 'AI अभ्यास टैब के ऊपर दाईं ओर भाषा बटन से सीखी जा रही भाषा जोड़ें या बदलें। हर भाषा का आपका स्तर अलग से सहेजा जाता है।', 'hu': 'Az AI-gyakorlás fül jobb felső sarkában lévő nyelvgombbal hozzáadhatod vagy válthatod a tanult nyelvet. A szinted nyelvenként külön mentődik.', 'id': 'Pakai tombol bahasa di kanan atas tab Latihan AI untuk menambah atau mengganti bahasa yang kamu pelajari. Levelmu disimpan terpisah untuk tiap bahasa.', 'it': 'Usa il pulsante della lingua in alto a destra nella scheda Pratica AI per aggiungere o cambiare la lingua che impari. Il livello viene salvato a parte per ognuna.', 'pl': 'Przyciskiem języka w prawym górnym rogu karty Ćwicz z AI dodasz lub zmienisz język nauki. Poziom jest zapisywany osobno dla każdego języka.', 'pt': 'Use o botão de idioma no canto superior direito da aba Prática AI para adicionar ou trocar o idioma que você aprende. Seu nível fica salvo separadamente para cada um.', 'ru': 'Кнопкой языка в правом верхнем углу вкладки «AI-практика» можно добавить или сменить изучаемый язык. Уровень сохраняется отдельно для каждого языка.', 'th': 'ใช้ปุ่มภาษาที่มุมขวาบนของแท็บฝึกกับ AI เพื่อเพิ่มหรือเปลี่ยนภาษาที่เรียน ระดับของแต่ละภาษาจะบันทึกแยกกัน', 'tr': 'Öğrendiğin dili eklemek ya da değiştirmek için AI pratiği sekmesinin sağ üstündeki dil düğmesini kullan. Seviyen her dil için ayrı tutulur.', 'vi': 'Dùng nút ngôn ngữ ở góc trên bên phải tab Luyện với AI để thêm hoặc đổi ngôn ngữ bạn đang học. Trình độ được lưu riêng cho từng ngôn ngữ.', 'kk': 'AI жаттығу қойындысының жоғарғы оң жағындағы тіл түймесі арқылы үйреніп жүрген тілді қосыңыз не ауыстырыңыз. Әр тілдің деңгейі бөлек сақталады.', 'km': 'ប្រើប៊ូតុងភាសានៅជ្រុងខាងស្តាំលើនៃផ្ទាំង ហាត់ជាមួយ AI ដើម្បីបន្ថែម ឬប្តូរភាសាដែលអ្នករៀន។ កម្រិតរបស់អ្នកត្រូវបានរក្សាទុកដាច់ដោយឡែកសម្រាប់ភាសានីមួយៗ។', 'lo': 'ໃຊ້ປຸ່ມພາສາຢູ່ມຸມຂວາເທິງຂອງແຖບ ຝຶກກັບ AI ເພື່ອເພີ່ມ ຫຼື ປ່ຽນພາສາທີ່ຮຽນ. ລະດັບຂອງແຕ່ລະພາສາຖືກບັນທຶກແຍກກັນ.', 'mn': 'AI дасгал табын баруун дээд буланд байгаа хэлний товчоор сурч буй хэлээ нэмэх эсвэл солиорой. Хэл бүрийн түвшин тусдаа хадгалагдана.', 'ms': 'Guna butang bahasa di bahagian atas kanan tab Latihan AI untuk menambah atau menukar bahasa yang anda pelajari. Tahap anda disimpan berasingan bagi setiap bahasa.', 'my': 'AI လေ့ကျင့် tab ရဲ့ ညာဘက်အပေါ်က ဘာသာစကားခလုတ်ကို သုံးပြီး လေ့လာနေတဲ့ ဘာသာစကားကို ထည့်နိုင် ပြောင်းနိုင်ပါတယ်။ ဘာသာစကားတစ်ခုချင်းစီအတွက် အဆင့်ကို သီးခြားသိမ်းထားပါတယ်။', 'nl': 'Met de taalknop rechtsboven in het tabblad AI-oefening voeg je een taal toe of wissel je van taal. Je niveau wordt per taal apart bewaard.', 'uz': 'O‘rganayotgan tilni qo‘shish yoki almashtirish uchun AI mashqi bo‘limining o‘ng yuqorisidagi til tugmasidan foydalaning. Daraja har bir til uchun alohida saqlanadi.'}, shot: 'learn', fx: 0.78, fy: 0.095),
];

// 언어 교환 두 장 — 5개 언어, 나머지는 영어.
const _exchangePages = <_Page>[
  _Page(Icons.people_alt_rounded, {
    'ko': '외국인 친구와 언어 교환',
    'en': 'Language exchange with real people',
    'ja': '世界の友達と言語交換',
    'zh': '和外国朋友语言交换',
    'tw': '和外國朋友語言交換',
    'ar': 'تبادل لغوي مع أشخاص حقيقيين',
    'de': 'Sprachaustausch mit echten Menschen',
    'el': 'Ανταλλαγή γλωσσών με αληθινούς ανθρώπους',
    'es': 'Intercambio de idiomas con personas reales',
    'fa': 'تبادل زبان با آدم‌های واقعی',
    'fil': 'Language exchange kasama ang totoong tao',
    'fr': 'Échange linguistique avec de vraies personnes',
    'hi': 'असली लोगों के साथ भाषा आदान-प्रदान',
    'hu': 'Nyelvcsere valódi emberekkel',
    'id': 'Tukar bahasa dengan orang sungguhan',
    'it': 'Scambio linguistico con persone reali',
    'kk': 'Нағыз адамдармен тіл алмасу',
    'km': 'ផ្លាស់ប្តូរភាសាជាមួយមនុស្សពិត',
    'lo': 'ແລກປ່ຽນພາສາກັບຄົນຈິງ',
    'mn': 'Жинхэнэ хүмүүстэй хэл солилцох',
    'ms': 'Pertukaran bahasa dengan orang sebenar',
    'my': 'တကယ့်လူတွေနဲ့ ဘာသာစကား ဖလှယ်ခြင်း',
    'nl': 'Taaluitwisseling met echte mensen',
    'pl': 'Wymiana językowa z prawdziwymi ludźmi',
    'pt': 'Intercâmbio de idiomas com pessoas reais',
    'ru': 'Языковой обмен с живыми людьми',
    'th': 'แลกเปลี่ยนภาษากับคนจริง ๆ',
    'tr': 'Gerçek insanlarla dil değişimi',
    'uz': 'Haqiqiy odamlar bilan til almashinuvi',
    'vi': 'Trao đổi ngôn ngữ với người thật',
  }, {
    'ko': '내가 배우는 언어를 쓰는 사람, 내 언어를 배우는 사람을 찾아 인사하세요. 서로 인사하면 대화방이 열려요.',
    'en': 'Find people who speak the language you learn and are learning yours. Say hello — when they say hello back, a chat opens.',
    'ja': 'あなたが学ぶ言語を話し、あなたの言語を学んでいる人を見つけてあいさつしましょう。お互いにあいさつするとチャットが開きます。',
    'zh': '找到会说你在学的语言、又在学你的语言的人，打个招呼。双方都打招呼后就能开始聊天。',
    'tw': '找到會說你在學的語言、又在學你的語言的人，打個招呼。雙方都打招呼後就能開始聊天。',
    'ar': 'اعثر على أشخاص يتحدثون اللغة التي تتعلمها ويتعلمون لغتك. ألقِ التحية — وعندما يردّون التحية، تُفتح محادثة.',
    'de': 'Finde Leute, die deine Lernsprache sprechen und deine Sprache lernen. Sag Hallo – sobald sie zurückgrüßen, öffnet sich ein Chat.',
    'el': 'Βρες άτομα που μιλούν τη γλώσσα που μαθαίνεις και μαθαίνουν τη δική σου. Πες ένα γεια — όταν σου απαντήσουν, ανοίγει συνομιλία.',
    'es': 'Encuentra personas que hablen el idioma que aprendes y que estén aprendiendo el tuyo. Salúdalas: cuando te devuelvan el saludo, se abrirá un chat.',
    'fa': 'کسانی را پیدا کنید که به زبانی که یاد می‌گیرید حرف می‌زنند و زبان شما را یاد می‌گیرند. سلام کنید — وقتی جواب سلامتان را بدهند، گفتگو باز می‌شود.',
    'fil': 'Maghanap ng taong gumagamit ng wikang pinag-aaralan mo at nag-aaral ng wika mo. Mag-hello — kapag nag-hello rin sila, magbubukas ang chat.',
    'fr': 'Trouvez des personnes qui parlent la langue que vous apprenez et qui apprennent la vôtre. Dites bonjour — quand elles répondent bonjour, un chat s’ouvre.',
    'hi': 'ऐसे लोग खोजें जो आपकी सीखी जा रही भाषा बोलते हों और आपकी भाषा सीख रहे हों। हैलो कहें — जब वे भी हैलो कहेंगे, चैट खुल जाएगी।',
    'hu': 'Keress olyanokat, akik a tanult nyelvedet beszélik, és a te nyelvedet tanulják. Köszönj — ha visszaköszönnek, megnyílik a chat.',
    'id': 'Temukan orang yang memakai bahasa yang kamu pelajari dan sedang belajar bahasamu. Sapa mereka — saat mereka membalas sapaan, obrolan terbuka.',
    'it': 'Trova persone che parlano la lingua che impari e stanno imparando la tua. Saluta: quando ricambiano il saluto, si apre una chat.',
    'kk': 'Сіз үйренетін тілде сөйлейтін және сіздің тіліңізді үйреніп жүрген адамдарды табыңыз. Сәлем жолдаңыз — олар да сәлем берсе, чат ашылады.',
    'km': 'រកមនុស្សដែលនិយាយភាសាដែលអ្នករៀន ហើយកំពុងរៀនភាសារបស់អ្នក។ សួរសុខទុក្ខ — ពេលពួកគេសួរសុខទុក្ខតបវិញ ការជជែកនឹងបើក។',
    'lo': 'ຊອກຫາຄົນທີ່ເວົ້າພາສາທີ່ເຈົ້າຮຽນ ແລະ ກຳລັງຮຽນພາສາຂອງເຈົ້າ. ທັກທາຍ — ເມື່ອເຂົາທັກທາຍກັບ ແຊັດຈະເປີດ.',
    'mn': 'Таны сурч буй хэлээр ярьдаг, таны хэлийг сурч байгаа хүмүүсийг олоорой. Мэнд илгээ — тэд хариу мэнд илгээвэл чат нээгдэнэ.',
    'ms': 'Cari orang yang bertutur dalam bahasa yang anda pelajari dan sedang belajar bahasa anda. Hantar salam — apabila mereka membalas salam, sembang akan dibuka.',
    'my': 'သင်လေ့လာနေတဲ့ ဘာသာစကားကို ပြောပြီး သင့်ဘာသာစကားကို လေ့လာနေသူတွေကို ရှာပါ။ နှုတ်ဆက်လိုက်ပါ — သူတို့က ပြန်နှုတ်ဆက်ရင် ချက်ပွင့်လာပါမယ်။',
    'nl': 'Vind mensen die de taal spreken die jij leert en die jouw taal leren. Zeg hallo — als ze hallo terugzeggen, gaat er een chat open.',
    'pl': 'Znajdź osoby, które mówią w języku, którego się uczysz, i uczą się twojego. Przywitaj się — gdy odpowiedzą powitaniem, otworzy się czat.',
    'pt': 'Encontre pessoas que falam o idioma que você aprende e estão aprendendo o seu. Diga olá — quando elas responderem, um chat se abre.',
    'ru': 'Находите людей, которые говорят на изучаемом вами языке и учат ваш. Поздоровайтесь — когда вам ответят тем же, откроется чат.',
    'th': 'หาคนที่พูดภาษาที่คุณเรียนและกำลังเรียนภาษาของคุณ ทักทายไป — เมื่อเขาทักกลับ แชทจะเปิดขึ้น',
    'tr': 'Öğrendiğin dili konuşan ve senin dilini öğrenen insanları bul. Selam ver — onlar da selam verince bir sohbet açılır.',
    'uz': 'Siz o‘rganayotgan tilda gaplashadigan va sizning tilingizni o‘rganayotgan odamlarni toping. Salom bering — ular ham salom bersa, suhbat ochiladi.',
    'vi': 'Tìm người nói ngôn ngữ bạn học và đang học ngôn ngữ của bạn. Hãy chào — khi họ chào lại, cuộc trò chuyện sẽ mở ra.',
  }, core: true, shot: 'exchange', fx: 0.86, fy: 0.36),
  _Page(Icons.edit_note_rounded, {
    'ko': '서로 고쳐 주고, 막히면 ✦ AI',
    'en': 'Correct each other. Stuck? Tap ✦ AI',
    'ja': 'お互いに添削。詰まったら ✦ AI',
    'zh': '互相纠正，卡住就点 ✦ AI',
    'tw': '互相糾正，卡住就點 ✦ AI',
    'ar': 'صحّحوا لبعضكم. تعثّرت؟ اضغط ✦ AI',
    'de': 'Korrigiert euch gegenseitig. Hängst du fest? Tippe auf ✦ AI',
    'el': 'Διορθώστε ο ένας τον άλλον. Κόλλησες; Πάτα ✦ AI',
    'es': 'Corríjanse entre sí. ¿Te atoraste? Toca ✦ AI',
    'fa': 'جمله‌های هم را اصلاح کنید. گیر کردید؟ ✦ AI را بزنید',
    'fil': 'Magtamaan. Na-stuck? I-tap ang ✦ AI',
    'fr': 'Corrigez-vous. Bloqué ? Touchez ✦ AI',
    'hi': 'एक-दूसरे को सुधारें। अटके? ✦ AI टैप करें',
    'hu': 'Javítsátok egymást. Elakadtál? ✦ AI',
    'id': 'Saling koreksi. Buntu? Ketuk ✦ AI',
    'it': 'Correggetevi a vicenda. Bloccato? Tocca ✦ AI',
    'kk': 'Бір-біріңізді түзетіңіз. Қиналдыңыз ба? ✦ AI түртіңіз',
    'km': 'កែឱ្យគ្នា។ ជាប់គាំង? ចុច ✦ AI',
    'lo': 'ແກ້ໃຫ້ກັນ. ຕິດຂັດບໍ? ແຕະ ✦ AI',
    'mn': 'Бие биенээ засаарай. Гацсан уу? ✦ AI дар',
    'ms': 'Saling membetulkan. Buntu? Ketik ✦ AI',
    'my': 'အချင်းချင်း ပြင်ပေးပါ။ စကားပြတ်နေလား? ✦ AI ကို နှိပ်ပါ',
    'nl': 'Verbeter elkaar. Vast? Tik op ✦ AI',
    'pl': 'Poprawiajcie się nawzajem. Brak słów? Stuknij ✦ AI',
    'pt': 'Corrijam um ao outro. Travou? Toque em ✦ AI',
    'ru': 'Исправляйте друг друга. Застряли? Нажмите ✦ AI',
    'th': 'แก้ให้กันและกัน คิดไม่ออก? แตะ ✦ AI',
    'tr': 'Birbirinizi düzeltin. Takıldın mı? ✦ AI\'ye dokun',
    'uz': 'Bir-biringizni tuzating. Qiynaldingizmi? ✦ AI ni bosing',
    'vi': 'Sửa câu cho nhau. Bí? Chạm ✦ AI',
  }, {
    'ko': '상대의 문장을 더 자연스럽게 고쳐 보내 주세요. 할 말이 막히면 ✦ AI 추천이 다음 문장을 써 주고, 말풍선을 누르면 번역돼요.',
    'en': 'Rewrite your partner’s sentence more naturally and send it back. When you are stuck, ✦ AI suggests your next line, and tapping a bubble translates it.',
    'ja': '相手の文をより自然に直して送りましょう。言葉に詰まったら ✦ AI が次の文を提案し、吹き出しをタップすると翻訳されます。',
    'zh': '把对方的句子改得更自然再发回去。不知道说什么时，✦ AI 会推荐下一句；点击气泡即可翻译。',
    'tw': '把對方的句子改得更自然再傳回去。不知道說什麼時，✦ AI 會推薦下一句；點擊對話框即可翻譯。',
    'ar': 'أعد كتابة جملة شريكك بشكل أكثر طبيعية وأرسلها له. وعندما تتعثر، يقترح ✦ AI جملتك التالية، والضغط على فقاعة يترجمها.',
    'de': 'Formuliere den Satz deines Partners natürlicher und schick ihn zurück. Wenn du nicht weiterweißt, schlägt ✦ AI deine nächste Zeile vor, und ein Tipp auf eine Blase übersetzt sie.',
    'el': 'Ξαναγράψε την πρόταση του φίλου σου πιο φυσικά και στείλ’ την πίσω. Όταν κολλάς, το ✦ AI προτείνει την επόμενη φράση σου, και με ένα πάτημα σε συννεφάκι γίνεται μετάφραση.',
    'es': 'Reescribe la frase de tu compañero de forma más natural y envíala de vuelta. Cuando te atores, ✦ AI sugiere tu siguiente frase, y al tocar una burbuja se traduce.',
    'fa': 'جملهٔ هم‌صحبتتان را طبیعی‌تر بنویسید و برایش بفرستید. وقتی گیر کردید، ✦ AI جملهٔ بعدی‌تان را پیشنهاد می‌دهد و با زدن روی حباب، ترجمه می‌شود.',
    'fil': 'Isulat ulit nang mas natural ang pangungusap ng partner mo at ipadala pabalik. Kapag na-stuck ka, magmumungkahi ang ✦ AI ng susunod mong linya, at isinasalin ang bubble kapag tinap.',
    'fr': 'Réécrivez la phrase de votre partenaire plus naturellement et renvoyez-la. Si vous bloquez, ✦ AI suggère votre prochaine phrase, et toucher une bulle la traduit.',
    'hi': 'पार्टनर के वाक्य को ज़्यादा स्वाभाविक बनाकर वापस भेजें। अटकने पर ✦ AI आपकी अगली लाइन सुझाता है, और बबल पर टैप करने से अनुवाद होता है।',
    'hu': 'Írd át a partnered mondatát természetesebben, és küldd vissza. Ha elakadsz, a ✦ AI javasolja a következő mondatodat, a buborékra koppintva pedig lefordul.',
    'id': 'Tulis ulang kalimat partnermu agar lebih alami lalu kirim balik. Saat buntu, ✦ AI menyarankan kalimat berikutnya, dan ketuk gelembung untuk menerjemahkannya.',
    'it': 'Riscrivi la frase del partner in modo più naturale e rimandala. Quando ti blocchi, ✦ AI ti suggerisce la prossima frase, e toccando un fumetto lo traduci.',
    'kk': 'Серіктесіңіздің сөйлемін табиғирақ етіп түзетіп, қайта жіберіңіз. Қиналғанда ✦ AI келесі сөйлеміңізді ұсынады, ал хабарламаны түртсеңіз, ол аударылады.',
    'km': 'កែប្រយោគរបស់ដៃគូឱ្យកាន់តែធម្មជាតិ ហើយផ្ញើត្រឡប់ទៅវិញ។ ពេលជាប់គាំង ✦ AI នឹងណែនាំប្រយោគបន្ទាប់ ហើយចុចលើសារណាមួយដើម្បីបកប្រែវា។',
    'lo': 'ແກ້ປະໂຫຍກຂອງຄູ່ພາສາໃຫ້ເປັນທຳມະຊາດກວ່າເກົ່າ ແລ້ວສົ່ງກັບ. ເມື່ອຕິດຂັດ ✦ AI ຈະແນະນຳປະໂຫຍກຕໍ່ໄປ, ແລະ ແຕະຂໍ້ຄວາມເພື່ອແປ.',
    'mn': 'Түншийнхээ өгүүлбэрийг илүү байгалийн болгож засаад буцааж илгээгээрэй. Гацвал ✦ AI дараагийн өгүүлбэрийг санал болгоно, мессеж дээр дарвал орчуулагдана.',
    'ms': 'Tulis semula ayat rakan anda dengan lebih semula jadi dan hantar kembali. Bila anda buntu, ✦ AI mencadangkan ayat seterusnya, dan ketik gelembung untuk menterjemahnya.',
    'my': 'မိတ်ဖက်ရဲ့ စာကြောင်းကို ပိုသဘာဝကျအောင် ပြန်ရေးပြီး ပြန်ပို့ပေးပါ။ စကားပြတ်နေရင် ✦ AI က နောက်စာကြောင်းကို အကြံပြုပေးပြီး စာပူဖောင်းကို နှိပ်ရင် ဘာသာပြန်ပေးပါတယ်။',
    'nl': 'Herschrijf de zin van je partner natuurlijker en stuur hem terug. Zit je vast, dan stelt ✦ AI je volgende zin voor, en met een tik op een bericht vertaal je het.',
    'pl': 'Przepisz zdanie partnera bardziej naturalnie i odeślij. Gdy utkniesz, ✦ AI podpowie kolejną wypowiedź, a stuknięcie dymka go przetłumaczy.',
    'pt': 'Reescreva a frase do parceiro de forma mais natural e envie de volta. Se travar, ✦ AI sugere sua próxima fala, e tocar num balão traduz a mensagem.',
    'ru': 'Перепишите фразу партнёра естественнее и отправьте обратно. Если застряли, ✦ AI подскажет следующую фразу, а нажатие на сообщение переведёт его.',
    'th': 'เขียนประโยคของคู่ภาษาใหม่ให้เป็นธรรมชาติขึ้นแล้วส่งกลับ เมื่อคิดไม่ออก ✦ AI จะแนะนำประโยคถัดไป และแตะข้อความเพื่อแปลได้',
    'tr': 'Partnerinin cümlesini daha doğal yazıp geri gönder. Takıldığında ✦ AI sıradaki cümleni önerir; bir mesaja dokunursan çevrilir.',
    'uz': 'Hamkoringiz gapini tabiiyroq qilib qayta yozing va yuboring. Qiynalsangiz, ✦ AI keyingi gapingizni taklif qiladi, xabarga bossangiz esa tarjima qilinadi.',
    'vi': 'Viết lại câu của bạn trao đổi cho tự nhiên hơn rồi gửi lại. Khi bí, ✦ AI gợi ý câu tiếp theo, và chạm vào tin nhắn để dịch.',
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
