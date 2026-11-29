import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../l10n/tr.dart';

/// 시험대비 DB (데이터방 `opic_db/testprep_db/` 인계분, 2026-06-08 매니페스트).
///
/// 번들 에셋:
///  - TOEIC S Q11 의견제시: items 50 + 합성확장 Q11x 149, 모델답안 중급/고급
///  - OPIc: Opus 오리지널 items 50, 초/중/고 3레벨 답안 (rationale 5축)
///  - (2026-10-19 제거) 제3자 교재에서 온 템플릿·핵심표현 파일 — 제3자 교재 저작물이라
///    배포 번들에서 뺐다(PC `D:\OneDrive\app project\talkverse\removed_assets_20261019\`).
///    `templates`·`generalExpressions` 는 빈 채로 남겨 UI 는 그대로 컴파일된다.
///
/// key_expressions의 `meaning_id`는 사다리 마스터로의 링크 — 18.8%만 링크된 게
/// 정상(시험 격식체 ↔ 사다리 #012 캐주얼 레지스터 차이). 링크된 표현만 앱에서
/// 사다리 점프를 제공하고, 미링크는 표현 단독 노출한다.
class TestPrepRepository {
  TestPrepRepository._();

  static TestPrepRepository? _instance;
  static TestPrepRepository get instance =>
      _instance ?? (throw StateError('TestPrepRepository.load() not awaited'));

  final Map<String, List<ExamItem>> _items = {}; // exam -> items
  final Map<String, List<ExamAnswer>> _answers = {}; // item_id -> answers
  final List<ExamTemplate> templates = [];
  final List<ExamKeyExpression> generalExpressions = []; // 토스 핵심표현 (문항 무관)
  final Map<String, int> _cursor = {}; // exam -> rotation position

  static const _base = 'assets/data/testprep';

  static Future<TestPrepRepository> load() async {
    final repo = TestPrepRepository._();
    // 2026-11-27: 출처를 확인하지 못한 Q11 원문항 50개(toeic_s_q11_*)는 번들에서 뺐다.
    for (final f in ['toeic_s_q11x_items.jsonl', 'opic_items.jsonl']) {
      for (final j in await _rows('$_base/$f')) {
        final item = ExamItem.fromJson(j);
        repo._items.putIfAbsent(item.exam, () => []).add(item);
      }
    }
    for (final f in ['toeic_s_q11x_answers.jsonl', 'opic_answers.jsonl']) {
      for (final j in await _rows('$_base/$f')) {
        final a = ExamAnswer.fromJson(j);
        repo._answers.putIfAbsent(a.itemId, () => []).add(a);
      }
    }
    // Shuffle each pool once (fixed seed → stable across hot reloads) so the
    // exam doesn't always open with item #1, then rotate from there.
    for (final list in repo._items.values) {
      list.shuffle(Random(7));
    }
    return _instance = repo;
  }

  static Future<List<Map<String, dynamic>>> _rows(String asset) async {
    final raw = await rootBundle.loadString(asset);
    return [
      for (final line in const LineSplitter().convert(raw))
        if (line.trim().isNotEmpty) jsonDecode(line) as Map<String, dynamic>,
    ];
  }

  /// Exams that actually have bundled items for this room's language, in
  /// onboarding-goal terms. The bundled pools (TOEIC S Q11, OPIc) are
  /// English-only — OPI 제3외국어 items aren't bundled yet, so non-English
  /// rooms get no exam chip and the coach persona's prompter covers OPI.
  List<String> examsForGoals(Set<String> goals, String targetLang) => [
        if (targetLang == 'en' && goals.contains('TOEIC')) 'TOEIC_S',
        if (targetLang == 'en' && goals.contains('OPIc')) 'OPIc',
      ];

  List<ExamItem> itemsFor(String exam) => _items[exam] ?? const [];

  /// Next item in the rotation for [exam] (null when no pool is bundled).
  ExamItem? nextItem(String exam) {
    final pool = _items[exam];
    if (pool == null || pool.isEmpty) return null;
    final i = _cursor.update(exam, (v) => v + 1, ifAbsent: () => 0);
    return pool[i % pool.length];
  }

  /// Model answers for an item, ordered low band → high band.
  List<ExamAnswer> answersFor(String itemId) {
    final list = [...?_answers[itemId]];
    list.sort((a, b) => a.bandRank.compareTo(b.bandRank));
    return list;
  }

  /// 만능 템플릿 for a question type (e.g. 'Q11').
  List<ExamTemplate> templatesFor(String questionType) =>
      templates.where((t) => t.questionType == questionType).toList();
}

class ExamItem {
  final String itemId;
  final String exam; // 'TOEIC_S' | 'OPIc'
  final String part; // 'Q11' (TOEIC) — OPIc has none
  final String type; // agree_disagree / preference / self_intro ...
  final String topic;
  final String topicKo;
  final Map<String, String> prompt; // lang -> prompt text

  ExamItem({
    required this.itemId,
    required this.exam,
    required this.part,
    required this.type,
    required this.topic,
    required this.topicKo,
    required this.prompt,
  });

  factory ExamItem.fromJson(Map<String, dynamic> j) => ExamItem(
        itemId: j['item_id'] as String,
        exam: (j['exam'] ?? '') as String,
        part: (j['part'] ?? '') as String,
        type: (j['type'] ?? '') as String,
        topic: (j['topic'] ?? '') as String,
        topicKo: (j['topic_ko'] ?? j['topic'] ?? '') as String,
        prompt: _langMap(j['prompt']),
      );

  /// 화면에 보이는 주제(한국어 화면은 topic_ko, 영어 화면은 topic — OPIc 은 'self_intro' 꼴이라 다듬는다).
  String get topicUi {
    if (uiKo && topicKo.isNotEmpty) return topicKo;
    if (topic.isEmpty) return topicKo;
    final c = _topicCjk[topic];
    if (c != null) {
      switch (uiLang) {
        case 'ja':
          return c.$1;
        case 'zh':
          return c.$2;
        case 'tw':
          return c.$3;
      }
    }
    final t = topic.replaceAll('_', ' ');
    return t[0].toUpperCase() + t.substring(1);
  }

  String promptIn(String lang) => prompt[lang] ?? prompt['en'] ?? prompt.values.first;

  /// 일본어·중국어(간체·번체) 화면용 주제 이름 (ja, zh, tw). 데이터의 topic 값이 키.
  static const _topicCjk = <String, (String, String, String)>{
    'cafe': ('カフェ', '咖啡馆', '咖啡廳'),
    'comparison_pastnow': ('過去と現在', '过去与现在', '過去與現在'),
    'domestic_travel': ('国内旅行', '国内旅行', '國內旅遊'),
    'exercise': ('運動・ジム', '运动/健身', '運動/健身'),
    'family_friend': ('家族・友だち', '家人/朋友', '家人/朋友'),
    'food_dining': ('食べ物・外食', '美食/外出就餐', '美食/外食'),
    'health': ('健康', '健康', '健康'),
    'hobby': ('趣味', '爱好', '嗜好'),
    'holidays': ('祝日・休日', '节日/假期', '節日/假期'),
    'housing': ('家・住まい', '住房/居住', '住家/居住'),
    'movies': ('映画', '电影', '電影'),
    'music': ('音楽', '音乐', '音樂'),
    'neighborhood': ('近所', '社区', '社區'),
    'overseas_travel': ('海外旅行', '出国旅行', '出國旅遊'),
    'park': ('公園', '公园', '公園'),
    'roleplay_friend': ('ロールプレイ・友だち', '角色扮演-朋友', '角色扮演-朋友'),
    'roleplay_hotel': ('ロールプレイ・ホテル', '角色扮演-酒店', '角色扮演-飯店'),
    'roleplay_store': ('ロールプレイ・お店', '角色扮演-商店', '角色扮演-商店'),
    'school': ('学校', '学校', '學校'),
    'self_intro': ('自己紹介', '自我介绍', '自我介紹'),
    'shopping': ('ショッピング', '购物', '購物'),
    'sports': ('スポーツ観戦', '观看体育比赛', '看運動比賽'),
    'tech_internet': ('インターネット・技術', '互联网/科技', '網路/科技'),
    'transportation': ('交通', '交通', '交通'),
    'unexpected_appointment': ('突発質問・約束', '突发题-约定', '突發題-約定'),
    'unexpected_bank': ('突発質問・銀行', '突发题-银行', '突發題-銀行'),
    'unexpected_bank2': ('突発質問・お金の習慣', '突发题-理财习惯', '突發題-理財習慣'),
    'unexpected_recycle': ('突発質問・リサイクル', '突发题-回收', '突發題-回收'),
    'weather_season': ('天気・季節', '天气/季节', '天氣/季節'),
    'work': ('仕事', '工作', '工作'),
    'Education': ('教育', '教育', '教育'),
    'Health': ('健康', '健康', '健康'),
    'Lifestyle': ('ライフスタイル', '生活方式', '生活型態'),
    'Media': ('メディア', '媒体', '媒體'),
    'Money': ('お金', '金钱', '金錢'),
    'Shopping': ('ショッピング', '购物', '購物'),
    'Society': ('社会', '社会', '社會'),
    'Technology': ('テクノロジー', '科技', '科技'),
    'Travel': ('旅行', '旅行', '旅遊'),
    'Work / Career': ('仕事・キャリア', '工作/职业', '工作/職涯'),
  };
}

class ExamAnswer {
  final String answerId;
  final String itemId;
  final String targetBand; // 초급/중급/고급
  final String bandActfl; // IL/IM2/IH...
  final String bandCefr; // B1/B2 (TOEIC만)
  final Map<String, String> text; // lang -> model answer
  final Map<String, String> structure; // position/reason1... (TOEIC)
  final Map<String, String> rationale; // 5축 (OPIc)
  final List<ExamKeyExpression> keyExpressions;
  final bool verified;

  ExamAnswer({
    required this.answerId,
    required this.itemId,
    required this.targetBand,
    required this.bandActfl,
    required this.bandCefr,
    required this.text,
    required this.structure,
    required this.rationale,
    required this.keyExpressions,
    required this.verified,
  });

  factory ExamAnswer.fromJson(Map<String, dynamic> j) => ExamAnswer(
        answerId: j['answer_id'] as String,
        itemId: j['item_id'] as String,
        targetBand: (j['target_band'] ?? '') as String,
        bandActfl: (j['band_actfl'] ?? '') as String,
        bandCefr: (j['band_cefr'] ?? '') as String,
        text: _langMap(j['text']),
        structure: _strMap(j['structure']),
        rationale: _strMap(j['rationale']),
        keyExpressions: ((j['key_expressions'] ?? []) as List)
            .map((e) => ExamKeyExpression.fromJson(e as Map<String, dynamic>))
            .toList(),
        verified: (j['verified'] ?? false) as bool,
      );

  String textIn(String lang) => text[lang] ?? text['en'] ?? text.values.first;

  /// 화면에 보이는 수준 이름. [targetBand] 는 데이터 값(비교용)이라 그대로 둔다.
  String get bandLabel => switch (targetBand) {
        '초급' => tr('초급', 'Beginner', ja: '初級', zh: '初级', tw: '初級'),
        '중급' => tr('중급', 'Intermediate', ja: '中級', zh: '中级', tw: '中級'),
        '고급' => tr('고급', 'Advanced', ja: '上級', zh: '高级', tw: '高級'),
        _ => targetBand,
      };

  int get bandRank => switch (targetBand) { '초급' => 0, '중급' => 1, '고급' => 2, _ => 3 };
}

class ExamKeyExpression {
  final String en;
  final String ko;
  final String hint; // usage / meaning_hint
  final int? meaningId; // 사다리 링크 (null = 미링크, 단독 노출)
  final double matchScore;

  ExamKeyExpression({
    required this.en,
    required this.ko,
    required this.hint,
    required this.meaningId,
    required this.matchScore,
  });

  factory ExamKeyExpression.fromJson(Map<String, dynamic> j) => ExamKeyExpression(
        en: (j['en'] ?? '') as String,
        ko: (j['ko'] ?? '') as String,
        hint: (j['usage'] ?? j['meaning_hint'] ?? '') as String,
        meaningId: j['meaning_id'] as int?,
        matchScore: ((j['match_score'] ?? 0) as num).toDouble(),
      );

  bool get linked => meaningId != null;
}

class ExamTemplate {
  final String questionType; // 'Q11'...
  final String name;
  final String purpose;
  final String pattern;

  ExamTemplate({
    required this.questionType,
    required this.name,
    required this.purpose,
    required this.pattern,
  });

  factory ExamTemplate.fromJson(Map<String, dynamic> j) => ExamTemplate(
        questionType: (j['question_type'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        purpose: (j['purpose'] ?? '') as String,
        pattern: (j['pattern'] ?? '') as String,
      );
}

Map<String, String> _langMap(dynamic v) => _strMap(v);

Map<String, String> _strMap(dynamic v) {
  if (v is! Map) return const {};
  return v.map((k, val) => MapEntry(k as String, val?.toString() ?? ''));
}
