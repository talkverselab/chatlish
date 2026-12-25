import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../l10n/tr.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import 'persona_tags.dart';

/// AI 봇 한 명 — 친구(MBTI × 나라 128명) 또는 전문 코치·레벨 튜터(12명).
/// 카탈로그는 `tools/build_personas.py` 가 만든 `assets/data/personas.json`.
/// 성격·말투 지시문은 서버(Worker)에만 있고, 앱은 [id] 만 보낸다.
class Bot {
  final String id;
  final bool isCoach;
  final String lang; // 이 봇이 말하는 언어 코드
  final String flag; // LangFlag 코드
  final String countryKo;
  final String countryEn; // 'the United States' 꼴(서버 프롬프트용 표기) — 화면에는 [country]
  final String mbti;
  final int drive; // 적극성 1 차분 · 2 보통 · 3 적극 (코치는 0)
  final String name;
  final int age;
  final String gender; // 'F' · 'M'
  final String city;
  final String jobRaw; // JSON 원문(코치 직함은 한국어) — 화면에는 [job]
  final List<String> hobbies;
  final String goal; // 코치: 맞는 온보딩 목표('OPIc'…)
  final String level; // 레벨 튜터: 'A1'…
  final String introRaw; // 코치 소개(JSON 원문, 한국어) — 화면에는 [intro]
  final String opener;

  const Bot({
    required this.id,
    required this.isCoach,
    required this.lang,
    required this.flag,
    required this.countryKo,
    this.countryEn = '',
    required this.mbti,
    this.drive = 0,
    required this.name,
    required this.age,
    this.gender = '',
    required this.city,
    required String job,
    required this.hobbies,
    required this.goal,
    required this.level,
    required String intro,
    required this.opener,
  })  : jobRaw = job,
        introRaw = intro;

  static Bot fromJson(Map<String, dynamic> m) => Bot(
        id: m['id'] as String,
        isCoach: m['kind'] == 'coach',
        lang: m['lang'] as String,
        flag: m['flag'] as String,
        countryKo: m['countryKo'] as String,
        countryEn: (m['countryEn'] as String?) ?? '',
        mbti: (m['mbti'] as String?) ?? '',
        drive: (m['drive'] as num?)?.toInt() ?? 0,
        name: m['name'] as String,
        age: (m['age'] as num).toInt(),
        gender: (m['gender'] as String?) ?? '',
        city: (m['city'] as String?) ?? '',
        job: (m['job'] as String?) ?? '',
        hobbies: ((m['hobbies'] as List?) ?? const []).cast<String>(),
        goal: (m['goal'] as String?) ?? '',
        level: (m['level'] as String?) ?? '',
        intro: (m['intro'] as String?) ?? '',
        opener: m['opener'] as String,
      );

  /// 영어 화면용 코치 직함·소개. personas.json 에는 한국어만 있어서(build_personas.py 가 영어 칸을
  /// 만들지 않음) 봇 id 로 여기서 맞춘다. 언어별 코스 튜터(`coach-<언어>-book`)는 규칙으로 만든다.
  static const _coachEn = <String, (String, String)>{
    'coach-opic': ('OPIc coach', 'Asks like a real OPIc interview, with one line of feedback on each answer'),
    'coach-toeic-speaking': ('TOEIC Speaking coach', 'Questions for each part and answer frameworks'),
    'coach-toeic': ('TOEIC (LC·RC) coach', 'Part 5 grammar and vocabulary quizzes, plus business expressions'),
    'coach-toefl': ('TOEFL Speaking coach', 'How to structure independent and integrated answers'),
    'coach-ielts': ('IELTS Speaking coach', 'Part 1–3 questions and tips to raise your band'),
    'coach-interview': ('Job interview coach', 'Real interview questions and help polishing your answers'),
    'coach-business': ('Business English coach', 'Role-plays for meetings, emails and small talk'),
    'coach-travel': ('Travel English coach', 'Role-plays at the airport, hotel and restaurant'),
    'level-a1': ('Beginner (A1) tutor', 'Slow and simple — very easy words and short sentences only'),
    'level-a2': ('Elementary (A2) tutor', 'Easy everyday talk, with past and future practice'),
    'level-b1': ('Intermediate (B1) tutor', 'Giving opinions and reasons, with linking words'),
    'level-b2': ('Upper-intermediate (B2) tutor', 'Native speed, idioms and nuance'),
    'coach-vi-opi': ('Vietnamese OPI & OPIc coach', 'Builds your own answer to examiner questions sentence by sentence, then you say it in full'),
    'coach-ja-jlpt': ('JLPT coach', 'JLPT grammar, vocabulary and reading questions'),
    'coach-ja-business': ('Business Japanese coach', 'Workplace Japanese and keigo practice'),
    'coach-zh-hsk': ('HSK coach', 'HSK vocabulary, grammar and reading questions'),
  };

  /// 일본어·중국어(간체 zh·번체 tw) 화면용 코치 직함·소개: id → (ja, zh, tw), 각각 (직함, 소개).
  static const _coachCjk = <String, ((String, String), (String, String), (String, String))>{
    'coach-opic': (('OPIcコーチ', '本番のOPIcインタビューのように質問し、答えるたびに一言フィードバック'), ('OPIc教练', '像真正的OPIc面试一样提问，每次回答都有一句反馈'), ('OPIc教練', '像真正的OPIc面試一樣提問，每次回答都有一句回饋')),
    'coach-toeic-speaking': (('TOEICスピーキングコーチ', 'パートごとの問題と回答の型をコーチング'), ('TOEIC口语教练', '分部分练习题目和答题框架'), ('TOEIC口說教練', '分部分練習題目和答題架構')),
    'coach-toeic': (('TOEIC（LC·RC）コーチ', 'Part 5の文法・語彙クイズとビジネス表現'), ('TOEIC（LC·RC）教练', 'Part 5 语法、词汇小测和商务表达'), ('TOEIC（LC·RC）教練', 'Part 5 文法、單字小測驗和商務用語')),
    'coach-toefl': (('TOEFLスピーキングコーチ', '独立型・統合型の答え方の組み立て'), ('TOEFL口语教练', '独立和综合口语题的答题结构'), ('TOEFL口說教練', '獨立和整合口說題的答題結構')),
    'coach-ielts': (('IELTSスピーキングコーチ', 'Part 1〜3の質問とバンドを上げるコツ'), ('IELTS口语教练', 'Part 1–3 题目和提分技巧'), ('IELTS口說教練', 'Part 1–3 題目和提分技巧')),
    'coach-interview': (('英語面接コーチ', '本番さながらの面接質問と回答のブラッシュアップ'), ('英语面试教练', '真实面试问题，帮你打磨回答'), ('英語面試教練', '真實面試問題，幫你打磨回答')),
    'coach-business': (('ビジネス英語コーチ', '会議・メール・雑談のロールプレイ'), ('商务英语教练', '会议、邮件和闲聊的角色扮演'), ('商務英語教練', '會議、Email 和閒聊的角色扮演')),
    'coach-travel': (('旅行英語コーチ', '空港・ホテル・レストランのロールプレイ'), ('旅行英语教练', '机场、酒店、餐厅情景角色扮演'), ('旅遊英語教練', '機場、飯店、餐廳情境角色扮演')),
    'level-a1': (('入門（A1）チューター', 'とてもやさしい単語でゆっくり、短い文だけ'), ('入门（A1）导师', '用很简单的词慢慢说，只用短句'), ('入門（A1）導師', '用很簡單的字慢慢說，只用短句')),
    'level-a2': (('初級（A2）チューター', 'やさしい日常会話で過去・未来の表現を練習'), ('初级（A2）导师', '简单的日常对话，练习过去和将来的表达'), ('初級（A2）導師', '簡單的日常對話，練習過去和未來的說法')),
    'level-b1': (('中級（B1）チューター', '意見と理由を言う練習、つなぎ言葉も'), ('中级（B1）导师', '练习表达观点和理由，以及连接词'), ('中級（B1）導師', '練習表達意見和理由，以及連接詞')),
    'level-b2': (('中上級（B2）チューター', 'ネイティブのスピード、慣用表現とニュアンス'), ('中高级（B2）导师', '母语者语速、习语和细微差别'), ('中高級（B2）導師', '母語人士語速、慣用語和語感')),
    'coach-vi-opi': (('ベトナム語OPI・OPIcコーチ', '試験官の質問への自分の答えを一文ずつ作り、最後に通して話す'), ('越南语OPI·OPIc教练', '逐句搭建你自己的考官问题回答，最后完整说一遍'), ('越南語OPI·OPIc教練', '逐句建立你自己的考官問題回答，最後完整說一遍')),
    'coach-ja-jlpt': (('JLPTコーチ', 'JLPTの文法・語彙・読解問題'), ('JLPT教练', 'JLPT 语法、词汇和阅读题'), ('JLPT教練', 'JLPT 文法、單字和閱讀題')),
    'coach-ja-business': (('ビジネス日本語コーチ', '職場で使う日本語と敬語の練習'), ('商务日语教练', '职场日语和敬语练习'), ('商務日語教練', '職場日語和敬語練習')),
    'coach-zh-hsk': (('HSKコーチ', 'HSKの語彙・文法・読解問題'), ('HSK教练', 'HSK 词汇、语法和阅读题'), ('HSK教練', 'HSK 單字、文法和閱讀題')),
  };

  /// 언어별 코스 튜터 직함용 언어 이름: 언어 코드 → (ja, zh, tw).
  static const _langCjk = <String, (String, String, String)>{
    'ja': ('日本語', '日语', '日語'),
    'zh': ('中国語', '中文', '中文'),
    'vi': ('ベトナム語', '越南语', '越南語'),
    'id': ('インドネシア語', '印尼语', '印尼語'),
    'th': ('タイ語', '泰语', '泰語'),
    'fil': ('フィリピン語', '菲律宾语', '菲律賓語'),
    'hi': ('ヒンディー語', '印地语', '印地語'),
    'ur': ('ウルドゥー語', '乌尔都语', '烏爾都語'),
    'ar-eg': ('アラビア語', '阿拉伯语', '阿拉伯語'),
    'fa': ('ペルシャ語', '波斯语', '波斯語'),
    'he': ('ヘブライ語', '希伯来语', '希伯來語'),
    'tr': ('トルコ語', '土耳其语', '土耳其語'),
    'de': ('ドイツ語', '德语', '德語'),
    'fr-fr': ('フランス語', '法语', '法語'),
    'es-mx': ('スペイン語', '西班牙语', '西班牙語'),
    'it': ('イタリア語', '意大利语', '義大利語'),
    'pt-br': ('ポルトガル語', '葡萄牙语', '葡萄牙語'),
    'nl': ('オランダ語', '荷兰语', '荷蘭語'),
    'sv': ('スウェーデン語', '瑞典语', '瑞典語'),
    'ru': ('ロシア語', '俄语', '俄語'),
    'pl': ('ポーランド語', '波兰语', '波蘭語'),
    'cs': ('チェコ語', '捷克语', '捷克語'),
    'hr': ('クロアチア語', '克罗地亚语', '克羅埃西亞語'),
    'bg': ('ブルガリア語', '保加利亚语', '保加利亞語'),
    'ro': ('ルーマニア語', '罗马尼亚语', '羅馬尼亞語'),
    'el': ('ギリシャ語', '希腊语', '希臘語'),
    'en': ('英語', '英语', '英語'),
    'hu': ('ハンガリー語', '匈牙利语', '匈牙利語'),
    'fi': ('フィンランド語', '芬兰语', '芬蘭語'),
    'sk': ('スロバキア語', '斯洛伐克语', '斯洛伐克語'),
    'sr': ('セルビア語', '塞尔维亚语', '塞爾維亞語'),
    'sw-ke': ('スワヒリ語', '斯瓦希里语', '史瓦希利語'),
    'uk': ('ウクライナ語', '乌克兰语', '烏克蘭語'),
    'da': ('デンマーク語', '丹麦语', '丹麥語'),
    'no': ('ノルウェー語', '挪威语', '挪威語'),
    'is': ('アイスランド語', '冰岛语', '冰島語'),
    'et': ('エストニア語', '爱沙尼亚语', '愛沙尼亞語'),
    'lv': ('ラトビア語', '拉脱维亚语', '拉脫維亞語'),
    'lt': ('リトアニア語', '立陶宛语', '立陶宛語'),
    'sl': ('スロベニア語', '斯洛文尼亚语', '斯洛維尼亞語'),
    'ca-es': ('カタルーニャ語', '加泰罗尼亚语', '加泰隆尼亞語'),
    'bn': ('ベンガル語', '孟加拉语', '孟加拉語'),
    'gu': ('グジャラート語', '古吉拉特语', '古吉拉特語'),
    'kn': ('カンナダ語', '卡纳达语', '卡納達語'),
    'ml': ('マラヤーラム語', '马拉雅拉姆语', '馬拉雅拉姆語'),
    'mr': ('マラーティー語', '马拉地语', '馬拉地語'),
    'pa': ('パンジャーブ語', '旁遮普语', '旁遮普語'),
    'ta': ('タミル語', '泰米尔语', '泰米爾語'),
    'te': ('テルグ語', '泰卢固语', '泰盧固語'),
    'zu': ('ズールー語', '祖鲁语', '祖魯語'),
    'ko': ('韓国語', '韩语', '韓語'),
  };

  /// 나라 이름: personas.json 의 countryEn 값 → (ja, zh, tw).
  static const _countryCjk = <String, (String, String, String)>{
    'Australia': ('オーストラリア', '澳大利亚', '澳洲'),
    'Bangladesh': ('バングラデシュ', '孟加拉国', '孟加拉'),
    'Bulgaria': ('ブルガリア', '保加利亚', '保加利亞'),
    'Brazil': ('ブラジル', '巴西', '巴西'),
    'Canada (Québec)': ('カナダ（ケベック）', '加拿大（魁北克）', '加拿大（魁北克）'),
    'Canada': ('カナダ', '加拿大', '加拿大'),
    'Czechia': ('チェコ', '捷克', '捷克'),
    'Germany': ('ドイツ', '德国', '德國'),
    'Denmark': ('デンマーク', '丹麦', '丹麥'),
    'Estonia': ('エストニア', '爱沙尼亚', '愛沙尼亞'),
    'Egypt': ('エジプト', '埃及', '埃及'),
    'the United States': ('アメリカ', '美国', '美國'),
    'Spain (Catalonia)': ('スペイン（カタルーニャ）', '西班牙（加泰罗尼亚）', '西班牙（加泰隆尼亞）'),
    'Finland': ('フィンランド', '芬兰', '芬蘭'),
    'France': ('フランス', '法国', '法國'),
    'the United Kingdom': ('イギリス', '英国', '英國'),
    'Greece': ('ギリシャ', '希腊', '希臘'),
    'Croatia': ('クロアチア', '克罗地亚', '克羅埃西亞'),
    'Hungary': ('ハンガリー', '匈牙利', '匈牙利'),
    'Indonesia': ('インドネシア', '印度尼西亚', '印尼'),
    'Israel': ('イスラエル', '以色列', '以色列'),
    'India': ('インド', '印度', '印度'),
    'Iran': ('イラン', '伊朗', '伊朗'),
    'Iceland': ('アイスランド', '冰岛', '冰島'),
    'Italy': ('イタリア', '意大利', '義大利'),
    'Japan': ('日本', '日本', '日本'),
    'Kenya': ('ケニア', '肯尼亚', '肯亞'),
    'South Korea': ('韓国', '韩国', '韓國'),
    'Lithuania': ('リトアニア', '立陶宛', '立陶宛'),
    'Latvia': ('ラトビア', '拉脱维亚', '拉脫維亞'),
    'Mexico': ('メキシコ', '墨西哥', '墨西哥'),
    'the Netherlands': ('オランダ', '荷兰', '荷蘭'),
    'Norway': ('ノルウェー', '挪威', '挪威'),
    'the Philippines': ('フィリピン', '菲律宾', '菲律賓'),
    'Pakistan': ('パキスタン', '巴基斯坦', '巴基斯坦'),
    'Poland': ('ポーランド', '波兰', '波蘭'),
    'Portugal': ('ポルトガル', '葡萄牙', '葡萄牙'),
    'Romania': ('ルーマニア', '罗马尼亚', '羅馬尼亞'),
    'Serbia': ('セルビア', '塞尔维亚', '塞爾維亞'),
    'Russia': ('ロシア', '俄罗斯', '俄羅斯'),
    'Saudi Arabia': ('サウジアラビア', '沙特阿拉伯', '沙烏地阿拉伯'),
    'Sweden': ('スウェーデン', '瑞典', '瑞典'),
    'Slovenia': ('スロベニア', '斯洛文尼亚', '斯洛維尼亞'),
    'Slovakia': ('スロバキア', '斯洛伐克', '斯洛伐克'),
    'Thailand': ('タイ', '泰国', '泰國'),
    'Türkiye': ('トルコ', '土耳其', '土耳其'),
    'Taiwan': ('台湾', '台湾', '台灣'),
    'Tanzania': ('タンザニア', '坦桑尼亚', '坦尚尼亞'),
    'Ukraine': ('ウクライナ', '乌克兰', '烏克蘭'),
    'Vietnam': ('ベトナム', '越南', '越南'),
    'South Africa': ('南アフリカ', '南非', '南非'),
    'China': ('中国', '中国', '中國'),
  };

  /// 영어 화면용 언어 이름('French (France)' → 'French').
  String get _langEn => Language.byCode(lang).name.replaceFirst(RegExp(r'\s*\(.*\)$'), '');

  /// 직함·직업(화면 언어에 맞춤). 친구의 직업은 그 봇의 언어 그대로다.
  String get job {
    if (!isCoach || uiKo) return jobRaw;
    final e = _coachEn[id];
    final c = _coachCjk[id];
    if (e != null) return tr(jobRaw, e.$1, ja: c?.$1.$1, zh: c?.$2.$1, tw: c?.$3.$1);
    if (id.endsWith('-book')) {
      final n = _langCjk[lang];
      return tr(jobRaw, '$_langEn course tutor',
          ja: n == null ? null : '${n.$1}コースチューター',
          zh: n == null ? null : '${n.$2}课程导师',
          tw: n == null ? null : '${n.$3}課程導師');
    }
    return jobRaw;
  }

  /// 코치 소개(화면 언어에 맞춤).
  String get intro {
    if (!isCoach || uiKo) return introRaw;
    final e = _coachEn[id];
    final c = _coachCjk[id];
    if (e != null) return tr(introRaw, e.$2, ja: c?.$1.$2, zh: c?.$2.$2, tw: c?.$3.$2);
    if (id.endsWith('-book')) {
      return tr(introRaw, 'Step-by-step course: I ask questions and check your answers',
          ja: 'ステップごとのコースで問題を出して、答えをチェックします',
          zh: '循序渐进的课程：出题并检查你的答案',
          tw: '循序漸進的課程：出題並檢查你的答案');
    }
    return introRaw;
  }

  /// 나라 이름(화면 언어에 맞춤). 영어는 'the United States' → 'United States'.
  String get country {
    if (uiKo || countryEn.isEmpty) return countryKo;
    final c = _countryCjk[countryEn];
    final en = countryEn.replaceFirst(RegExp(r'^the '), '');
    return tr(countryKo, en, ja: c?.$1, zh: c?.$2, tw: c?.$3);
  }

  /// 사는 곳 한 줄: 한국어 '미국 Seattle', 일본어·중국어 'アメリカ Seattle' 꼴, 영어 'Seattle, United States'.
  String get place => switch (uiLang) {
        'ko' => '$countryKo $city'.trim(),
        'ja' || 'zh' || 'tw' => '$country $city'.trim(),
        _ => [city, country].where((x) => x.isNotEmpty).join(', '),
      };

  /// 적극성 라벨(화면 언어에 맞춤).
  String get driveKo => switch (drive) {
        1 => tr('차분', 'Calm', ja: 'おだやか', zh: '沉稳', tw: '沉穩'),
        2 => tr('보통', 'Easygoing', ja: 'ふつう', zh: '随和', tw: '隨和'),
        3 => tr('적극', 'Outgoing', ja: '積極的', zh: '主动', tw: '主動'),
        _ => '',
      };

  /// 채팅 목록·방 제목에 쓰는 한 줄 — 항상 AI 임이 드러난다.
  String get subtitle => isCoach
      ? tr('AI 코치 · $job', 'AI coach · $job', ja: 'AIコーチ · $job', zh: 'AI教练 · $job', tw: 'AI教練 · $job', /*L10N*/ x: {'ar': 'مدرّب AI · $job', 'de': 'AI-Coach · $job', 'el': 'AI coach · $job', 'es': 'Coach AI · $job', 'fa': 'مربی AI · $job', 'fil': 'AI coach · $job', 'fr': 'Coach IA · $job', 'hi': 'AI कोच · $job', 'hu': 'AI-tanár · $job', 'id': 'Pelatih AI · $job', 'it': 'Coach AI · $job', 'kk': 'AI коуч · $job', 'km': 'គ្រូបង្វឹក AI · $job', 'lo': 'ໂຄ້ຊ AI · $job', 'mn': 'AI дасгалжуулагч · $job', 'ms': 'Jurulatih AI · $job', 'my': 'AI နည်းပြ · $job', 'nl': 'AI-coach · $job', 'pl': 'Trener AI · $job', 'pt': 'Coach AI · $job', 'ru': 'AI-коуч · $job', 'th': 'โค้ช AI · $job', 'tr': 'AI koç · $job', 'uz': 'AI murabbiy · $job', 'vi': 'Huấn luyện viên AI · $job'} /*END*/)
      : tr('AI 친구 · $mbti · $countryKo $city', 'AI friend · $mbti · $place',
          ja: 'AIフレンド · $mbti · $place', zh: 'AI朋友 · $mbti · $place', tw: 'AI朋友 · $mbti · $place', /*L10N*/ x: {'ar': 'صديق AI · $mbti · $place', 'de': 'AI-Freund · $mbti · $place', 'el': 'AI φίλος · $mbti · $place', 'es': 'Amigo AI · $mbti · $place', 'fa': 'دوست AI · $mbti · $place', 'fil': 'AI friend · $mbti · $place', 'fr': 'Ami IA · $mbti · $place', 'hi': 'AI दोस्त · $mbti · $place', 'hu': 'AI-barát · $mbti · $place', 'id': 'Teman AI · $mbti · $place', 'it': 'Amico AI · $mbti · $place', 'kk': 'AI дос · $mbti · $place', 'km': 'មិត្ត AI · $mbti · $place', 'lo': 'ໝູ່ AI · $mbti · $place', 'mn': 'AI найз · $mbti · $place', 'ms': 'Kawan AI · $mbti · $place', 'my': 'AI သူငယ်ချင်း · $mbti · $place', 'nl': 'AI-vriend · $mbti · $place', 'pl': 'Znajomy AI · $mbti · $place', 'pt': 'Amigo AI · $mbti · $place', 'ru': 'AI-друг · $mbti · $place', 'th': 'เพื่อน AI · $mbti · $place', 'tr': 'AI arkadaş · $mbti · $place', 'uz': 'AI doʻst · $mbti · $place', 'vi': 'Bạn AI · $mbti · $place'} /*END*/);

  /// 매칭 카드용 프로필. 사진은 사람 얼굴이 아니라 풍경(AI 라서 가짜 얼굴을 쓰지 않는다).
  MatchProfile toProfile() => MatchProfile(
        name: name,
        age: age,
        city: isCoach ? tr('AI 코치', 'AI coach', ja: 'AIコーチ', zh: 'AI教练', tw: 'AI教練') : city,
        country: country,
        photos: [Img.city(id)],
        nativeLang: lang,
        fluent: const [],
        learning: [appState.nativeLang],
        level: level,
        bio: isCoach ? '$job\n$intro' : '$mbti${drive > 0 ? ' · $driveKo' : ''} · $job\n${hobbies.join(' · ')}',
        interests: isCoach ? [job] : [mbti, ...PersonaTags.labelsOf(this), ...hobbies],
        prompts: [PromptCard(tr('첫 인사', 'First hello', ja: '最初のあいさつ', zh: '第一句问候', tw: '第一句問候'), opener)],
        online: true,
        botId: id,
      );
}

class BotRepository {
  BotRepository._();
  static final List<Bot> all = [];
  static final Map<String, Bot> _byId = {};

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data/personas.json');
    all
      ..clear()
      ..addAll((jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(Bot.fromJson));
    _byId
      ..clear()
      ..addEntries(all.map((b) => MapEntry(b.id, b)));
    await PersonaTags.load();
  }

  static Bot? byId(String? id) => id == null ? null : _byId[id];

  /// 매칭 덱 — 사용자가 고르지 않는다. 학습 언어를 쓰는 봇만, 이미 매칭된 봇은 빼고:
  /// ① 내 레벨 전담 튜터 ② 내 목표(OPIc·TOEIC…)에 맞는 전문 코치 ③ 친구들(날마다 다른 순서) ④ 나머지 코치.
  static List<Bot> deck() {
    final lang = appState.targetLang;
    final matched = appState.matchedBots.toSet();
    final pool = all.where((b) => b.lang == lang && !matched.contains(b.id)).toList();
    final now = DateTime.now();
    final rnd = Random(now.year * 1000 + now.month * 50 + now.day);
    final friends = pool.where((b) => !b.isCoach).toList()..shuffle(rnd);
    final coaches = pool.where((b) => b.isCoach).toList();
    final first = <Bot>[
      ...coaches.where((b) => b.level.isNotEmpty && b.level == appState.level),
      ...coaches.where((b) => b.goal.isNotEmpty && appState.goals.contains(b.goal)),
    ];
    final rest = coaches.where((b) => !first.contains(b) && b.level.isEmpty).toList()..shuffle(rnd);
    // 친구 3명마다 남은 코치 1명을 끼워 넣는다.
    final out = <Bot>[...first];
    var r = 0;
    for (var i = 0; i < friends.length; i++) {
      out.add(friends[i]);
      if (i % 3 == 2 && r < rest.length) out.add(rest[r++]);
    }
    out.addAll(rest.skip(r));
    return out;
  }
}
