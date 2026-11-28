import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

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

  String promptIn(String lang) => prompt[lang] ?? prompt['en'] ?? prompt.values.first;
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
