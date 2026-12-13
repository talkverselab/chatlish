import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../l10n/tr.dart';
import 'bot_repository.dart';

/// AI 친구 관심사 태그(2026-12-11, 사용자 "AI 챗봇 검색이 안되네 페르소나 별로 태그들도 넣어줘").
/// 봇별 태그 키 = `assets/data/persona_tags.json`(만드는 법 `tools/persona_tags/build.py`).
/// 이름은 21개 언어 — 검색은 모든 언어 이름으로 찾는다(한국어 화면에서 'music' 으로 쳐도 됨).
class PersonaTags {
  PersonaTags._();

  static const _langs = ['ko', 'en', 'ja', 'zh', 'tw', 'ar', 'de', 'el', 'es', 'fa', 'fil', 'fr', 'hi', 'hu', 'id', 'it', 'pl', 'pt', 'ru', 'th', 'tr', 'vi', 'kk', 'km', 'lo', 'mn', 'ms', 'my', 'nl', 'uz'];

  /// 키 → 언어 순서(_langs)대로 '|' 로 이은 이름.
  static const labels = <String, String>{
    'sports': '운동·스포츠|Sports|スポーツ|运动|運動|رياضة|Sport|Αθλητισμός|Deportes|ورزش|Sports|Sport|खेल|Sport|Olahraga|Sport|Sport|Esportes|Спорт|กีฬา|Spor|Thể thao|Спорт|កីឡា|ກິລາ|Спорт|Sukan|အားကစား|Sport|Sport',
    'outdoor': '아웃도어·자연|Outdoors|アウトドア|户外|戶外|الطبيعة|Natur|Φύση|Naturaleza|طبیعت‌گردی|Outdoors|Plein air|आउटडोर|Természet|Alam terbuka|Natura|Natura|Natureza|Природа|กิจกรรมกลางแจ้ง|Doğa|Dã ngoại|Табиғат|ធម្មជាតិ|ກິດຈະກຳກາງແຈ້ງ|Байгаль|Aktiviti luar|ပြင်ပလှုပ်ရှားမှု|Buitenleven|Tabiat',
    'travel': '여행|Travel|旅行|旅行|旅行|سفر|Reisen|Ταξίδια|Viajes|سفر|Paglalakbay|Voyage|यात्रा|Utazás|Traveling|Viaggi|Podróże|Viagens|Путешествия|ท่องเที่ยว|Seyahat|Du lịch|Саяхат|ធ្វើដំណើរ|ທ່ອງທ່ຽວ|Аялал|Melancong|ခရီးသွား|Reizen|Sayohat',
    'food': '음식·요리|Food|グルメ・料理|美食|美食|طعام|Essen|Φαγητό|Comida|غذا|Pagkain|Cuisine|खाना|Gasztronómia|Kuliner|Cucina|Jedzenie|Culinária|Еда|อาหาร|Yemek|Ẩm thực|Тамақ|អាហារ|ອາຫານ|Хоол|Makanan|အစားအစာ|Eten|Taomlar',
    'music': '음악|Music|音楽|音乐|音樂|موسيقى|Musik|Μουσική|Música|موسیقی|Musika|Musique|संगीत|Zene|Musik|Musica|Muzyka|Música|Музыка|ดนตรี|Müzik|Âm nhạc|Музыка|តន្ត្រី|ດົນຕີ|Хөгжим|Muzik|ဂီတ|Muziek|Musiqa',
    'movies': '영화·드라마|Movies & TV|映画・ドラマ|影视|影視|أفلام|Filme|Ταινίες|Cine|فیلم|Pelikula|Cinéma|फ़िल्में|Filmek|Film|Cinema|Filmy|Filmes|Кино|ภาพยนตร์|Film|Phim ảnh|Кино|ភាពយន្ត|ຮູບເງົາ ແລະ ຊີຣີ|Кино, цуврал|Filem & TV|ရုပ်ရှင်နဲ့ တီဗီ|Films & series|Kino va seriallar',
    'books': '독서·글쓰기|Books|読書|读书|閱讀|قراءة|Bücher|Βιβλία|Libros|کتاب|Libro|Lecture|किताबें|Könyvek|Buku|Libri|Książki|Livros|Книги|หนังสือ|Kitap|Sách|Кітаптар|សៀវភៅ|ປຶ້ມ|Ном|Buku|စာအုပ်|Boeken|Kitoblar',
    'art': '미술·만들기|Art & craft|アート|艺术|藝術|فن|Kunst|Τέχνη|Arte|هنر|Sining|Art|कला|Művészet|Seni|Arte|Sztuka|Arte|Искусство|ศิลปะ|Sanat|Nghệ thuật|Өнер|សិល្បៈ|ສິລະປະ ແລະ ຫັດຖະກຳ|Урлаг, урлал|Seni & kraf|အနုပညာနဲ့ လက်မှု|Kunst & creatief|Sanʼat va hunar',
    'photo': '사진·영상|Photo & video|写真・動画|摄影|攝影|تصوير|Foto|Φωτογραφία|Fotografía|عکاسی|Litrato|Photo|फ़ोटोग्राफ़ी|Fotó|Foto|Fotografia|Fotografia|Fotografia|Фото|ถ่ายภาพ|Fotoğraf|Nhiếp ảnh|Фото-видео|រូបថត និងវីដេអូ|ຮູບຖ່າຍ ແລະ ວິດີໂອ|Зураг, видео|Foto & video|ဓာတ်ပုံနဲ့ ဗီဒီယို|Foto & video|Foto va video',
    'games': '게임|Games|ゲーム|游戏|遊戲|ألعاب|Spiele|Παιχνίδια|Juegos|بازی|Laro|Jeux|गेम्स|Játékok|Game|Giochi|Gry|Jogos|Игры|เกม|Oyun|Trò chơi|Ойындар|ហ្គេម|ເກມ|Тоглоом|Permainan|ဂိမ်း|Games|Oʻyinlar',
    'anime': '애니·만화|Anime & manga|アニメ・マンガ|动漫|動漫|أنمي|Anime|Anime|Anime|انیمه|Anime|Anime|एनीमे|Anime|Anime|Anime|Anime|Anime|Аниме|อนิเมะ|Anime|Anime|Аниме|អានីមេ|ອະນິເມະ ແລະ ມັງງະ|Аниме, манга|Anime & manga|အန်နီမေးနဲ့ မန်ဂါ|Anime & manga|Anime va manga',
    'tech': 'IT·테크|Tech|IT・テック|科技|科技|تقنية|Technik|Τεχνολογία|Tecnología|فناوری|Teknolohiya|Tech|टेक|Technológia|Teknologi|Tecnologia|Technologia|Tecnologia|Технологии|เทคโนโลยี|Teknoloji|Công nghệ|Технология|បច្ចេកវិទ្យា|ເຕັກໂນໂລຊີ|Технологи|Teknologi|နည်းပညာ|Tech|Texnologiya',
    'science': '과학|Science|科学|科学|科學|علوم|Wissenschaft|Επιστήμη|Ciencia|علم|Agham|Sciences|विज्ञान|Tudomány|Sains|Scienza|Nauka|Ciência|Наука|วิทยาศาสตร์|Bilim|Khoa học|Ғылым|វិទ្យាសាស្ត្រ|ວິທະຍາສາດ|Шинжлэх ухаан|Sains|သိပ္ပံ|Wetenschap|Fan',
    'business': '비즈니스·경제|Business|ビジネス|商业|商業|أعمال|Business|Επιχειρήσεις|Negocios|کسب‌وکار|Negosyo|Business|बिज़नेस|Üzlet|Bisnis|Business|Biznes|Negócios|Бизнес|ธุรกิจ|İş dünyası|Kinh doanh|Бизнес|អាជីវកម្ម|ທຸລະກິດ|Бизнес|Perniagaan|စီးပွားရေး|Zakelijk|Biznes',
    'education': '교육·공부|Education|教育・勉強|教育|教育|تعليم|Bildung|Εκπαίδευση|Educación|آموزش|Edukasyon|Éducation|शिक्षा|Oktatás|Pendidikan|Istruzione|Edukacja|Educação|Образование|การศึกษา|Eğitim|Giáo dục|Білім|ការអប់រំ|ການສຶກສາ|Боловсрол|Pendidikan|ပညာရေး|Onderwijs|Taʼlim',
    'health': '건강·명상|Wellness|健康・ヨガ|健康|健康|صحة|Gesundheit|Υγεία|Bienestar|سلامتی|Kalusugan|Bien-être|सेहत|Egészség|Kesehatan|Benessere|Zdrowie|Bem-estar|Здоровье|สุขภาพ|Sağlık|Sức khỏe|Денсаулық|សុខភាព|ສຸຂະພາບ|Эрүүл мэнд|Kesejahteraan|ကျန်းမာရေး|Wellness|Salomatlik',
    'fashion': '패션·뷰티|Fashion & beauty|ファッション|时尚|時尚|موضة|Mode|Μόδα|Moda|مد|Fashion|Mode|फ़ैशन|Divat|Fashion|Moda|Moda|Moda|Мода|แฟชั่น|Moda|Thời trang|Сән|ម៉ូដ និងសម្រស់|ແຟຊັ່ນ ແລະ ຄວາມງາມ|Загвар, гоо сайхан|Fesyen & kecantikan|ဖက်ရှင်နဲ့ အလှအပ|Mode & beauty|Moda va goʻzallik',
    'animals': '반려동물|Pets & animals|ペット・動物|宠物|寵物|حيوانات|Tiere|Ζώα|Animales|حیوانات|Hayop|Animaux|पालतू जानवर|Állatok|Hewan|Animali|Zwierzęta|Animais|Животные|สัตว์เลี้ยง|Hayvanlar|Thú cưng|Жануарлар|សត្វចិញ្ចឹម|ສັດລ້ຽງ|Амьтад|Haiwan kesayangan|အိမ်မွေးတိရစ္ဆာန်|Dieren|Uy hayvonlari',
    'dance': '춤|Dance|ダンス|舞蹈|舞蹈|رقص|Tanz|Χορός|Baile|رقص|Sayaw|Danse|नृत्य|Tánc|Tari|Danza|Taniec|Dança|Танцы|เต้นรำ|Dans|Khiêu vũ|Би|រាំ|ການເຕັ້ນ|Бүжиг|Tarian|အက|Dans|Raqs',
    'history': '역사·문화|History & culture|歴史・文化|历史文化|歷史文化|تاريخ|Geschichte|Ιστορία|Historia|تاریخ|Kasaysayan|Histoire|इतिहास|Történelem|Sejarah|Storia|Historia|História|История|ประวัติศาสตร์|Tarih|Lịch sử|Тарих|ប្រវត្តិ និងវប្បធម៌|ປະຫວັດສາດ ແລະ ວັດທະນະທຳ|Түүх, соёл|Sejarah & budaya|သမိုင်းနဲ့ ယဉ်ကျေးမှု|Geschiedenis & cultuur|Tarix va madaniyat',
    'social': '봉사·모임|Community|交流・ボランティア|社交公益|社交公益|مجتمع|Gemeinschaft|Κοινότητα|Comunidad|اجتماع|Komunidad|Communauté|समुदाय|Közösség|Komunitas|Comunità|Społeczność|Comunidade|Сообщество|ชุมชน|Topluluk|Cộng đồng|Қауымдастық|សហគមន៍|ຊຸມຊົນ|Олон нийт|Komuniti|အသိုင်းအဝိုင်း|Community|Hamjamiyat',
    'cars': '자동차·바이크|Cars & bikes|車・バイク|汽车|汽車|سيارات|Autos|Αυτοκίνητα|Coches|خودرو|Sasakyan|Voitures|गाड़ियाँ|Autók|Otomotif|Motori|Motoryzacja|Carros|Авто|รถยนต์|Arabalar|Xe cộ|Көліктер|ឡាន និងម៉ូតូ|ລົດ ແລະ ລົດຈັກ|Машин, мотоцикл|Kereta & motosikal|ကားနဲ့ ဆိုင်ကယ်|Auto\'s & motoren|Avto va moto',
  };

  /// 모든 봇에 붙는 낱말 — 'AI 챗봇'·'AI 친구' 로 찾으면 다 나온다.
  static const _aiWords = 'ai 챗봇 봇 chatbot bot チャットボット ボット 聊天机器人 機器人 机器人 روبوت chatbot sohbet botu trò chuyện';
  static const _friendWords = '친구 friend 友達 フレンド 朋友 صديق freund φίλος amigo دوست kaibigan ami दोस्त barát teman amico znajomy друг เพื่อน arkadaş bạn';
  static const _coachWords = '코치 튜터 선생님 coach tutor teacher コーチ 先生 教练 教練 老师 مدرّب lehrer δάσκαλος profesor مربی guro professeur कोच tanár guru insegnante nauczyciel professor учитель ครู öğretmen giáo viên';
  static const _female = {'여자', '여성', 'female', 'woman', 'women', 'girl', '女', '女性', '女生'};
  static const _male = {'남자', '남성', 'male', 'man', 'men', 'boy', '男', '男性', '男生'};

  static final Map<String, List<String>> _byBot = {};
  static final Map<String, String> _hay = {};

  static Future<void> load() async {
    try {
      final raw = jsonDecode(await rootBundle.loadString('assets/data/persona_tags.json')) as Map<String, dynamic>;
      _byBot
        ..clear()
        ..addAll(raw.map((k, v) => MapEntry(k, (v as List).cast<String>().where(labels.containsKey).toList())));
    } catch (_) {}
  }

  static List<String> of(String botId) => _byBot[botId] ?? const [];

  /// 화면 언어의 태그 이름.
  static String label(String key) {
    final parts = (labels[key] ?? key).split('|');
    final i = _langs.indexOf(uiLang);
    return parts.length > (i < 0 ? 1 : i) ? parts[i < 0 ? 1 : i] : parts.first;
  }

  /// 화면에 보일 태그(화면 언어) — 관심사 태그만. MBTI 는 따로 보인다.
  static List<String> labelsOf(Bot b) => [for (final k in of(b.id)) label(k)];

  static String _haystack(Bot b) => _hay.putIfAbsent(b.id, () {
        final mbti = b.mbti.toUpperCase();
        final words = <String>[
          b.name, b.city, b.countryKo, b.countryEn, b.country, b.jobRaw, b.job, ...b.hobbies, mbti,
          if (mbti.startsWith('E')) '외향 extrovert 外向' else if (mbti.startsWith('I')) '내향 introvert 内向',
          _aiWords,
          if (b.isCoach) ...[_coachWords, b.goal, b.level, b.introRaw, b.intro] else _friendWords,
          for (final k in of(b.id)) labels[k]!.replaceAll('|', ' '),
        ];
        return words.join(' ').toLowerCase();
      });

  /// 낱말마다(띄어쓰기로 나눔) 모두 맞아야 한다. 성별·나이대(20대·30s)는 정확히 같은 낱말일 때만.
  static bool matches(Bot b, String query) {
    final terms = query.toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    final hay = _haystack(b);
    for (final t in terms) {
      if (_female.contains(t)) {
        if (b.gender != 'F') return false;
        continue;
      }
      if (_male.contains(t)) {
        if (b.gender != 'M') return false;
        continue;
      }
      final age = RegExp(r'^(\d0)(대|s|代|岁|歳)?$').firstMatch(t);
      if (age != null && !b.isCoach) {
        final d = int.parse(age.group(1)!);
        if (b.age < d || b.age >= d + 10) return false;
        continue;
      }
      if (!hay.contains(t)) return false;
    }
    return true;
  }
}
