import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_colors.dart';

/// Image helpers — deterministic, photographic, reliable (with gradient
/// fallback in [SmartImage] when offline). Swap for real assets later.
class Img {
  static String person(String seed, {int w = 900, int h = 1200}) =>
      'https://picsum.photos/seed/tvp_$seed/$w/$h';
  static String city(String seed, {int w = 1200, int h = 1600}) =>
      'https://picsum.photos/seed/tvc_$seed/$w/$h';
}

class Language {
  final String code; // 'ko','en','ja','zh','tw','vi','mn','id'
  final String name; // English name
  final String native; // endonym
  const Language(this.code, this.name, this.native);

  static const all = <Language>[
    Language('ko', 'Korean', '한국어'),
    Language('en', 'English', 'English'),
    Language('ja', 'Japanese', '日本語'),
    Language('zh', 'Chinese', '中文'),
    Language('tw', 'Chinese (TW)', '繁體中文'),
    Language('vi', 'Vietnamese', 'Tiếng Việt'),
    Language('id', 'Indonesian', 'Bahasa'),
    Language('th', 'Thai', 'ไทย'),
    // 2026-11-24: AI 친구 언어 확장(tools/personas/locales.py 와 코드가 같아야 한다)
    Language('fil', 'Filipino', 'Filipino'),
    Language('hi', 'Hindi', 'हिन्दी'),
    Language('bn', 'Bengali', 'বাংলা'),
    Language('gu', 'Gujarati', 'ગુજરાતી'),
    Language('kn', 'Kannada', 'ಕನ್ನಡ'),
    Language('ml', 'Malayalam', 'മലയാളം'),
    Language('mr', 'Marathi', 'मराठी'),
    Language('pa', 'Punjabi', 'ਪੰਜਾਬੀ'),
    Language('ta', 'Tamil', 'தமிழ்'),
    Language('te', 'Telugu', 'తెలుగు'),
    Language('ur', 'Urdu', 'اردو'),
    Language('ar-eg', 'Arabic (Egypt)', 'العربية (مصر)'),
    Language('ar-sa', 'Arabic (Saudi)', 'العربية (السعودية)'),
    Language('fa', 'Persian', 'فارسی'),
    Language('he', 'Hebrew', 'עברית'),
    Language('tr', 'Turkish', 'Türkçe'),
    Language('sw-ke', 'Swahili (Kenya)', 'Kiswahili (Kenya)'),
    Language('sw-tz', 'Swahili (Tanzania)', 'Kiswahili (Tanzania)'),
    Language('zu', 'Zulu', 'isiZulu'),
    Language('de', 'German', 'Deutsch'),
    Language('fr-fr', 'French (France)', 'Français (France)'),
    Language('fr-ca', 'French (Canada)', 'Français (Canada)'),
    Language('es-mx', 'Spanish (Mexico)', 'Español (México)'),
    Language('it', 'Italian', 'Italiano'),
    Language('pt-br', 'Portuguese (Brazil)', 'Português (Brasil)'),
    Language('pt-pt', 'Portuguese (Portugal)', 'Português (Portugal)'),
    Language('nl', 'Dutch', 'Nederlands'),
    Language('ca-es', 'Catalan', 'Català'),
    Language('da', 'Danish', 'Dansk'),
    Language('sv', 'Swedish', 'Svenska'),
    Language('no', 'Norwegian', 'Norsk'),
    Language('fi', 'Finnish', 'Suomi'),
    Language('is', 'Icelandic', 'Íslenska'),
    Language('et', 'Estonian', 'Eesti'),
    Language('lv', 'Latvian', 'Latviešu'),
    Language('lt', 'Lithuanian', 'Lietuvių'),
    Language('ru', 'Russian', 'Русский'),
    Language('uk', 'Ukrainian', 'Українська'),
    Language('pl', 'Polish', 'Polski'),
    Language('cs', 'Czech', 'Čeština'),
    Language('sk', 'Slovak', 'Slovenčina'),
    Language('sl', 'Slovenian', 'Slovenščina'),
    Language('hr', 'Croatian', 'Hrvatski'),
    Language('sr', 'Serbian', 'Српски'),
    Language('bg', 'Bulgarian', 'Български'),
    Language('ro', 'Romanian', 'Română'),
    Language('hu', 'Hungarian', 'Magyar'),
    Language('el', 'Greek', 'Ελληνικά'),
  ];

  static Language byCode(String c) =>
      all.firstWhere((l) => l.code == c, orElse: () => all.first);
}

enum Proficiency { beginner, intermediate, advanced, native }

extension ProficiencyX on Proficiency {
  String get label => switch (this) {
        Proficiency.beginner => tr('입문', 'Beginner', ja: '入門', zh: '入门', tw: '入門'),
        Proficiency.intermediate => tr('중급', 'Intermediate', ja: '中級', zh: '中级', tw: '中級'),
        Proficiency.advanced => tr('고급', 'Advanced', ja: '上級', zh: '高级', tw: '高級'),
        Proficiency.native => tr('모국어', 'Native', ja: '母語', zh: '母语', tw: '母語'),
      };
}

/// An AI conversation persona (TOEFL examiner / OPIC rater / K-fandom friend …).
class Persona {
  final String id;
  final String name;
  final String _tagline;
  final String _taglineEn;
  final String _taglineJa;
  final String _taglineZh;
  final String _taglineTw;

  /// 말투 설명(한국어 원문) — 대화 프롬프트로도 나가므로 번역하지 않는다. 화면에는 [toneUi].
  final String tone;
  final String _toneEn;
  final String _toneJa;
  final String _toneZh;
  final String _toneTw;
  final String avatarSeed;
  final IconData icon;
  final List<Color> gradient;
  final Color accent;
  final String targetLang;
  const Persona({
    required this.id,
    required this.name,
    required String tagline,
    String taglineEn = '',
    String taglineJa = '',
    String taglineZh = '',
    String taglineTw = '',
    required this.tone,
    String toneEn = '',
    String toneJa = '',
    String toneZh = '',
    String toneTw = '',
    required this.avatarSeed,
    required this.icon,
    required this.gradient,
    required this.accent,
    this.targetLang = 'en',
  })  : _tagline = tagline,
        _taglineEn = taglineEn,
        _taglineJa = taglineJa,
        _taglineZh = taglineZh,
        _taglineTw = taglineTw,
        _toneEn = toneEn,
        _toneJa = toneJa,
        _toneZh = toneZh,
        _toneTw = toneTw;

  static String? _opt(String s) => s.isEmpty ? null : s;

  /// 화면에 보이는 한 줄 소개(화면 언어에 맞춤).
  String get tagline => tr(_tagline, _taglineEn.isEmpty ? _tagline : _taglineEn,
      ja: _opt(_taglineJa), zh: _opt(_taglineZh), tw: _opt(_taglineTw));

  /// 화면에 보이는 말투 설명(화면 언어에 맞춤).
  String get toneUi => tr(tone, _toneEn.isEmpty ? tone : _toneEn,
      ja: _opt(_toneJa), zh: _opt(_toneZh), tw: _opt(_toneTw));
}

/// One rung of the expression ladder (CEFR-graded register).
///
/// The first three fields are the original prototype shape (kept so the old
/// hand-written [Mock.ladders] still compile). [reading]/[delta]/[isNext] were
/// added when wiring the real v2 content DB ([LadderRepository]): a learner
/// reading a CJK/Thai rung needs the pronunciation, and the delta tags explain
/// *why* the next rung is better.
class LadderRung {
  final String level; // 'A1','A2','B1','B2'  or merged 'A1-A2'
  final String text;
  final String note; // when/why to use
  final String? reading; // furigana / pinyin / RTGS / romaja — null for Latin scripts
  final List<String> delta; // why this rung is a step up (delta_tag enums)
  final bool isNext; // true = the recommended "+1" rung for the user's level
  const LadderRung(
    this.level,
    this.text,
    this.note, {
    this.reading,
    this.delta = const [],
    this.isNext = false,
  });

  /// Levels can arrive merged ('A1-A2') from languages that collapse the bottom
  /// two CEFR bands; colour by the lowest band present.
  Color get color => switch (level.split('-').first) {
        'A1' => const Color(0xFF34C759),
        'A2' => const Color(0xFF30B0C7),
        'B1' => AppColors.teal,
        'B2' => AppColors.indigo,
        'B2+' => AppColors.coral, // 천장 — 원어민 수준 자연스러움
        _ => AppColors.inkSoft,
      };
}

/// A suggestion shown in the chat — the rising/falling expression ladder.
class LadderSuggestion {
  final String intent; // what the user is trying to say
  final List<LadderRung> rungs;
  const LadderSuggestion(this.intent, this.rungs);
}

/// Display labels for the v3 delta enum codes (the "why this rung is better"
/// tags). The DB ships language-neutral enum codes; the app localizes them —
/// this is the ko table. (Add en/ja/… maps the same way for other UIs.)
/// Final 10-code set per `_RESPONSE_preburst_from_data_room.md`; `LENGTH` is
/// internal-only and must never reach the UI (filtered in the repository).
const deltaLabelKo = <String, String>{
  'HEDGE': '완곡어법',
  'IDIOM': '관용표현',
  'COLLOCATION': '연어 결합',
  'VOCAB_UP': '어휘 고급화',
  'NUANCE': '뉘앙스',
  'POLITENESS': '공손함',
  'RAPPORT': '친근감',
  'CLAUSE_UP': '문장 확장',
  'EMPHASIS': '강조',
  'INDIRECT': '간접화법',
};

const deltaLabelEn = <String, String>{
  'HEDGE': 'Hedging',
  'IDIOM': 'Idiom',
  'COLLOCATION': 'Collocation',
  'VOCAB_UP': 'Richer vocabulary',
  'NUANCE': 'Nuance',
  'POLITENESS': 'Politeness',
  'RAPPORT': 'Friendliness',
  'CLAUSE_UP': 'Longer sentence',
  'EMPHASIS': 'Emphasis',
  'INDIRECT': 'Indirect phrasing',
};

const deltaLabelJa = <String, String>{
  'HEDGE': '婉曲表現',
  'IDIOM': '慣用表現',
  'COLLOCATION': 'コロケーション',
  'VOCAB_UP': '語彙レベルアップ',
  'NUANCE': 'ニュアンス',
  'POLITENESS': '丁寧さ',
  'RAPPORT': '親しみ',
  'CLAUSE_UP': '文の拡張',
  'EMPHASIS': '強調',
  'INDIRECT': '間接的な言い方',
};

const deltaLabelZh = <String, String>{
  'HEDGE': '委婉表达',
  'IDIOM': '习语',
  'COLLOCATION': '固定搭配',
  'VOCAB_UP': '词汇升级',
  'NUANCE': '语感',
  'POLITENESS': '礼貌',
  'RAPPORT': '亲切感',
  'CLAUSE_UP': '句子扩展',
  'EMPHASIS': '强调',
  'INDIRECT': '间接说法',
};

const deltaLabelTw = <String, String>{
  'HEDGE': '委婉說法',
  'IDIOM': '慣用語',
  'COLLOCATION': '固定搭配',
  'VOCAB_UP': '字彙升級',
  'NUANCE': '語感',
  'POLITENESS': '禮貌',
  'RAPPORT': '親切感',
  'CLAUSE_UP': '句子擴展',
  'EMPHASIS': '強調',
  'INDIRECT': '間接說法',
};

/// 화면 언어에 맞는 라벨 표(코드 → 라벨).
Map<String, String> get deltaLabels => switch (uiLang) {
      'ko' => deltaLabelKo,
      'ja' => deltaLabelJa,
      'zh' => deltaLabelZh,
      'tw' => deltaLabelTw,
      _ => deltaLabelEn,
    };

String deltaLabel(String code) => deltaLabels[code] ?? code;

class ChatMessage {
  final String text;
  final bool mine;
  final String time;
  final String? translation;
  final String? usedLevel; // if sent from a ladder rung
  final bool fromPersona;
  /// 음성 메시지(2026-11-26): 폰에 저장된 녹음 파일(m4a)과 길이(초). [text] 는 서버(GB10 Whisper)가 받아쓴 글.
  final String? audioPath;
  final int audioSec;
  /// 받아쓰는 중(아직 [text] 가 비어 있음).
  final bool pending;
  /// 발음 점수(1~5, 학습 언어로 말한 음성 메시지에만). 0 = 없음.
  final int pron;
  /// 발음이 잘 안 들렸을 때 "이 문장을 말하신 건가요?" 후보(고르면 비운다).
  final List<String> candidates;
  /// 보낸 시각(epoch ms) — 30일 지난 메시지를 지우는 데 쓴다(2026-12-11). 예전에 저장된 메시지는 처음 읽을 때의 시각을 받는다.
  final int ts;
  ChatMessage({
    required this.text,
    required this.mine,
    required this.time,
    this.translation,
    this.usedLevel,
    this.fromPersona = false,
    this.audioPath,
    this.audioSec = 0,
    this.pending = false,
    this.pron = 0,
    this.candidates = const [],
    int? ts,
  }) : ts = ts ?? DateTime.now().millisecondsSinceEpoch;
}

class PromptCard {
  final String question;
  final String answer;
  const PromptCard(this.question, this.answer);
}

/// A swipeable / discoverable person.
class MatchProfile {
  final String name;
  final int age;
  final String city;
  final String country;
  final List<String> photos;
  final String nativeLang;
  final List<String> fluent;
  final List<String> learning;
  final String level; // their level in the language I teach
  final String bio;
  final List<String> interests;
  final List<PromptCard> prompts;
  final bool verified;
  final bool online;
  final double distanceKm;
  final String? botId; // null 이 아니면 AI 봇(BotRepository) — 카드·방에 AI 표시
  const MatchProfile({
    required this.name,
    required this.age,
    required this.city,
    required this.country,
    required this.photos,
    required this.nativeLang,
    required this.fluent,
    required this.learning,
    required this.level,
    required this.bio,
    required this.interests,
    required this.prompts,
    this.verified = false,
    this.online = false,
    this.distanceKm = 0,
    this.botId,
  });
}

/// A community list entry (Tandem-style row).
class CommunityUser {
  final String name;
  final String photoSeed;
  final String status;
  final String nativeLang;
  final String learningLang;
  final bool online;
  final int extraLangs;
  final double lat; // for travel map
  final double lng;
  const CommunityUser({
    required this.name,
    required this.photoSeed,
    required this.status,
    required this.nativeLang,
    required this.learningLang,
    required this.online,
    this.extraLangs = 0,
    this.lat = 0,
    this.lng = 0,
  });
}

/// A chat thread (AI persona or matched human).
class ChatThread {
  final String name;
  final String photoSeed;
  final String last;
  final String time;
  final int unread;
  final bool online;
  final bool isPersona;
  final String nativeLang;
  final String learningLang; // the language *I* practise in this room
  final bool needsReply;
  final String? botId; // 매칭된 AI 봇의 방
  const ChatThread({
    required this.name,
    required this.photoSeed,
    required this.last,
    required this.time,
    required this.unread,
    required this.online,
    required this.nativeLang,
    required this.learningLang,
    this.isPersona = false,
    this.needsReply = false,
    this.botId,
  });
}
