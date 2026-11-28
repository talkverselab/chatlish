import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 문화 함의 + 위험도 큐레이션 시드 (기획 메모 10 — G. 문화 함의 / J. 위험도).
///
/// "표면 뜻과 진짜 의미가 다른 표현"과 "잘못 쓰면 실수가 되는 표현"의 소규모
/// 내장 셋. Phase 2에서 마스터 DB의 risk/implication 라벨로 대체될 자리 —
/// 지금은 사다리/리포트 UI가 이 축을 다룰 수 있음을 보여주는 파일럿.
class NuanceEntry {
  final String lang; // 표현의 언어
  final String phrase; // 매칭할 표면 문자열
  final int risk; // 1 안전 · 2 주의 · 3 위험 · 4 매우 위험
  final String literal; // 직접(사전) 의미
  final String implied; // 문화 함의 — 진짜 의미
  final String tip; // 한 줄 사용 팁/경고
  const NuanceEntry(
      this.lang, this.phrase, this.risk, this.literal, this.implied, this.tip);

  String get riskLabel =>
      const ['', '안전', '주의', '위험', '매우 위험'][risk.clamp(1, 4)];

  Color get riskColor => switch (risk) {
        1 => AppColors.teal,
        2 => AppColors.warn,
        _ => AppColors.danger,
      };
}

class NuanceData {
  NuanceData._();

  static const entries = <NuanceEntry>[
    // ---- ko --------------------------------------------------------------
    NuanceEntry('ko', '괜찮아요', 2, '양호하다', '거절·위로·허락·확인 — 4가지 맥락에서 전혀 다른 뜻',
        '거절인지 허락인지 앞뒤 맥락을 꼭 확인하세요'),
    NuanceEntry('ko', '밥 먹었어', 1, '식사 여부 질문', '안부 인사·관심 표현으로 쓰일 때가 대부분',
        '진짜 식사 초대가 아닐 수 있어요 — 가볍게 답하면 충분'),
    NuanceEntry('ko', '한번 봅시다', 2, '만나자는 제안', '빈말이거나 완곡한 보류인 경우가 많음',
        '구체적 날짜가 없으면 약속으로 믿지 마세요'),
    NuanceEntry('ko', '수고하세요', 3, '노고를 격려하는 인사', '아랫사람이 윗사람에게 쓰면 무례하게 들림',
        '윗사람에게는 "고생 많으셨습니다"가 안전해요'),
    NuanceEntry('ko', '아무거나', 2, '무엇이든 좋다', '선택을 떠넘기는 무성의한 인상을 줄 수 있음',
        '"저는 다 좋아요, ○○ 어때요?"가 더 부드러워요'),
    NuanceEntry('ko', '밥 한번 먹자', 2, '식사 약속 제안', '친교 인사말(빈말)일 확률이 높음',
        '날짜가 나오기 전까진 인사로 받아들이세요'),
    NuanceEntry('ko', '됐어요', 3, '충분하다', '차가운 거절·짜증으로 들리기 쉬움',
        '정중히 거절할 땐 "괜찮습니다, 감사합니다"'),
    // ---- en --------------------------------------------------------------
    NuanceEntry('en', "I'm fine", 2, '잘 지낸다', '제안에 대한 거절("필요 없어요")일 때가 많음',
        '안부 답변과 제안 거절, 두 용법을 구분하세요'),
    NuanceEntry('en', 'Interesting', 2, '흥미롭다', '미지근한 반응·완곡한 회의감일 수 있음',
        '진짜 감탄은 "That\'s amazing" 쪽이에요'),
    NuanceEntry('en', 'We should hang out sometime', 2, '같이 놀자는 제안',
        '가벼운 인사치레일 수 있음', '구체적 제안이 따라오는지 지켜보세요'),
    // ---- ja --------------------------------------------------------------
    NuanceEntry('ja', '考えておきます', 3, '생각해 보겠다', '사실상 완곡한 거절',
        '수락을 기대하지 마세요 — 재촉은 실례'),
    NuanceEntry('ja', '大丈夫です', 2, '괜찮다', '수락이 아니라 거절("필요 없습니다")인 경우가 많음',
        '문맥으로 Yes/No를 판별하세요'),
    // ---- zh --------------------------------------------------------------
    NuanceEntry('zh', '改天请你吃饭', 2, '언젠가 밥을 사겠다', '친교 인사말(빈말)일 확률이 높음',
        '날짜가 없으면 인사로 받아들이세요'),
    NuanceEntry('zh', '随便', 2, '아무거나', '무관심·살짝 언짢음으로 들릴 수 있음',
        '"都可以，你决定吧"가 더 부드러워요'),
  ];

  /// 문장 안에 큐레이션된 표현이 들어 있으면 해당 엔트리 반환.
  static NuanceEntry? match(String text, String lang) {
    final t = lang == 'en' ? text.toLowerCase() : text;
    for (final e in entries) {
      if (e.lang != lang) continue;
      final p = lang == 'en' ? e.phrase.toLowerCase() : e.phrase;
      if (t.contains(p)) return e;
    }
    return null;
  }

  static List<NuanceEntry> forLang(String lang) =>
      entries.where((e) => e.lang == lang).toList();
}

/// 메타학습 표현 (기획 메모 10-T) — 학습자가 앱 밖에서도 스스로 배울 수 있게
/// 하는 "생존 표현". A1·A2 단계에서 챗 컴포저 위에 퀵칩으로 노출.
const survivalPhrases = <String, List<String>>{
  'ko': ['이거 한국어로 뭐예요?', '다시 한 번 말씀해 주세요', '이게 무슨 뜻이에요?'],
  'en': [
    'How do you say this in English?',
    'Could you say that again?',
    'What does that mean?'
  ],
  'ja': ['これは日本語で何と言いますか？', 'もう一度お願いします', 'どういう意味ですか？'],
  'zh': ['这个用中文怎么说？', '请再说一遍', '这是什么意思？'],
};

List<String> survivalFor(String lang) =>
    survivalPhrases[lang] ?? survivalPhrases['en']!;
