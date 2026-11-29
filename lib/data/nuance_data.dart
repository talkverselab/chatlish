import 'package:flutter/material.dart';

import '../l10n/tr.dart';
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
  final String _literal; // 직접(사전) 의미
  final String _implied; // 문화 함의 — 진짜 의미
  final String _tip; // 한 줄 사용 팁/경고
  final List<String> _en; // 영어 화면용 [literal, implied, tip]
  final List<String> _ja; // 일본어 화면용
  final List<String> _zh; // 중국어(간체) 화면용
  final List<String> _tw; // 중국어(번체) 화면용
  const NuanceEntry(this.lang, this.phrase, this.risk, String literal, String implied, String tip,
      [this._en = const [], this._ja = const [], this._zh = const [], this._tw = const []])
      : _literal = literal,
        _implied = implied,
        _tip = tip;

  static String? _at(List<String> l, int i) => l.length > i ? l[i] : null;

  String _pick(String ko, int i) =>
      tr(ko, _at(_en, i) ?? ko, ja: _at(_ja, i), zh: _at(_zh, i), tw: _at(_tw, i));

  String get literal => _pick(_literal, 0);
  String get implied => _pick(_implied, 1);
  String get tip => _pick(_tip, 2);

  String get riskLabel => [
        '',
        tr('안전', 'Safe', ja: '安全', zh: '安全', tw: '安全'),
        tr('주의', 'Careful', ja: '注意', zh: '注意', tw: '注意'),
        tr('위험', 'Risky', ja: '危険', zh: '危险', tw: '危險'),
        tr('매우 위험', 'Very risky', ja: 'とても危険', zh: '非常危险', tw: '非常危險'),
      ][risk.clamp(1, 4)];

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
        '거절인지 허락인지 앞뒤 맥락을 꼭 확인하세요',
        ["It's fine",
          'Refusing, comforting, allowing, checking — four very different meanings by context',
          'Check the context to tell a "no" from a "yes"'],
        ['大丈夫です', '断る・慰める・許す・確認する — 文脈で4つのまったく違う意味に', '断りか許可か、前後の文脈を必ず確認しましょう'],
        ['还好/没事', '拒绝、安慰、允许、确认 — 不同语境下意思完全不同', '一定要看上下文，分清是拒绝还是答应'],
        ['還好/沒事', '拒絕、安慰、允許、確認 — 不同情境下意思完全不同', '一定要看上下文，分清是拒絕還是答應']),
    NuanceEntry('ko', '밥 먹었어', 1, '식사 여부 질문', '안부 인사·관심 표현으로 쓰일 때가 대부분',
        '진짜 식사 초대가 아닐 수 있어요 — 가볍게 답하면 충분',
        ['Asking if you have eaten',
          'Mostly a greeting or a way of showing care',
          'It may not be a real meal invite — a light answer is enough'],
        ['ご飯を食べたかという質問', 'たいていはあいさつや気づかいの表現', '本当の食事の誘いではないかも — 軽く答えればOK'],
        ['问你吃饭了没', '大多是打招呼、表示关心', '不一定是真的约饭 — 轻松回答就好'],
        ['問你吃飯了沒', '大多是打招呼、表示關心', '不一定是真的約吃飯 — 輕鬆回答就好']),
    NuanceEntry('ko', '한번 봅시다', 2, '만나자는 제안', '빈말이거나 완곡한 보류인 경우가 많음',
        '구체적 날짜가 없으면 약속으로 믿지 마세요',
        ["Let's meet sometime",
          'Often just polite talk, or a soft way to put things off',
          "Don't count on it as a plan unless there's a date"],
        ['今度会いましょうという提案', '社交辞令や、やんわり先送りすることが多い', '具体的な日にちがなければ約束だと思わないで'],
        ['提议改天见面', '常常只是客套话，或委婉地推迟', '没有具体日期就别当成约定'],
        ['提議改天見面', '常常只是客套話，或委婉地延後', '沒有具體日期就別當成約定']),
    NuanceEntry('ko', '수고하세요', 3, '노고를 격려하는 인사', '아랫사람이 윗사람에게 쓰면 무례하게 들림',
        '윗사람에게는 "고생 많으셨습니다"가 안전해요',
        ['A greeting that thanks someone for their effort',
          'Sounds rude when said to someone senior',
          'To seniors, "고생 많으셨습니다" is the safe choice'],
        ['相手の苦労をねぎらうあいさつ', '目下から目上に使うと失礼に聞こえる', '目上の人には「고생 많으셨습니다」が無難です'],
        ['慰问对方辛苦的问候', '晚辈对长辈说会显得不礼貌', '对长辈说“고생 많으셨습니다”更稳妥'],
        ['慰問對方辛苦的問候', '晚輩對長輩說會顯得不禮貌', '對長輩說「고생 많으셨습니다」比較保險']),
    NuanceEntry('ko', '아무거나', 2, '무엇이든 좋다', '선택을 떠넘기는 무성의한 인상을 줄 수 있음',
        '"저는 다 좋아요, ○○ 어때요?"가 더 부드러워요',
        ['Anything is fine',
          "Can seem careless, like you're pushing the choice onto others",
          '"저는 다 좋아요, ○○ 어때요?" sounds softer'],
        ['何でもいい', '選択を人任せにする、投げやりな印象を与えることも', '「저는 다 좋아요, ○○ 어때요?」のほうがやわらかい'],
        ['什么都行', '可能显得敷衍，像把选择推给别人', '说“저는 다 좋아요, ○○ 어때요?”更委婉'],
        ['什麼都可以', '可能顯得敷衍，像把選擇推給別人', '說「저는 다 좋아요, ○○ 어때요?」比較委婉']),
    NuanceEntry('ko', '밥 한번 먹자', 2, '식사 약속 제안', '친교 인사말(빈말)일 확률이 높음',
        '날짜가 나오기 전까진 인사로 받아들이세요',
        ["Let's grab a meal",
          'Very likely a friendly greeting, not a real plan',
          'Treat it as a greeting until a date comes up'],
        ['食事に行こうという提案', '親しみを込めたあいさつ（社交辞令）の可能性が高い', '日にちが出るまではあいさつとして受け取りましょう'],
        ['约吃饭的提议', '很可能只是客套的问候', '在定下日期之前，当作问候就好'],
        ['約吃飯的提議', '很可能只是客套的問候', '在約好日期之前，當作問候就好']),
    NuanceEntry('ko', '됐어요', 3, '충분하다', '차가운 거절·짜증으로 들리기 쉬움',
        '정중히 거절할 땐 "괜찮습니다, 감사합니다"',
        ["That's enough",
          'Easily sounds like a cold refusal or annoyance',
          'To decline politely, say "괜찮습니다, 감사합니다"'],
        ['もう十分です', '冷たい断りやイライラに聞こえやすい', '丁寧に断るなら「괜찮습니다, 감사합니다」'],
        ['够了', '很容易听起来像冷淡拒绝或不耐烦', '礼貌拒绝时说“괜찮습니다, 감사합니다”'],
        ['夠了', '很容易聽起來像冷淡拒絕或不耐煩', '禮貌拒絕時說「괜찮습니다, 감사합니다」']),
    // ---- en --------------------------------------------------------------
    NuanceEntry('en', "I'm fine", 2, '잘 지낸다', '제안에 대한 거절("필요 없어요")일 때가 많음',
        '안부 답변과 제안 거절, 두 용법을 구분하세요',
        ["I'm doing well",
          'Often a way to turn down an offer ("No, thanks")',
          'Tell apart the two uses: answering "How are you?" and declining an offer'],
        ['元気です', '申し出を断る（「いりません」）ときによく使う', '「元気？」への返事と申し出の断り、2つの使い方を区別しましょう'],
        ['我很好', '常用来拒绝别人的提议（“不用了”）', '分清两种用法：回答“你好吗”和拒绝提议'],
        ['我很好', '常用來拒絕別人的提議（「不用了」）', '分清兩種用法：回答「你好嗎」和拒絕提議']),
    NuanceEntry('en', 'Interesting', 2, '흥미롭다', '미지근한 반응·완곡한 회의감일 수 있음',
        '진짜 감탄은 "That\'s amazing" 쪽이에요',
        ['It interests me',
          'Can be a lukewarm reaction or polite doubt',
          'Real excitement sounds more like "That\'s amazing"'],
        ['興味深い', '気のない反応や、遠回しな疑いのことも', '本当に感心したときは "That\'s amazing" のほう'],
        ['很有意思', '可能是冷淡的反应或委婉的怀疑', '真心赞叹更像是 "That\'s amazing"'],
        ['很有意思', '可能是冷淡的反應或委婉的懷疑', '真心讚嘆比較像 "That\'s amazing"']),
    NuanceEntry('en', 'We should hang out sometime', 2, '같이 놀자는 제안',
        '가벼운 인사치레일 수 있음', '구체적 제안이 따라오는지 지켜보세요',
        ['A suggestion to spend time together',
          'Can be just a friendly thing to say',
          'See if a concrete plan follows'],
        ['一緒に遊ぼうという提案', '軽いあいさつ代わりのことも', '具体的な誘いが続くか見てみましょう'],
        ['提议一起出去玩', '可能只是随口的客套话', '看看后面有没有具体的邀约'],
        ['提議一起出去玩', '可能只是隨口的客套話', '看看後面有沒有具體的邀約']),
    // ---- ja --------------------------------------------------------------
    NuanceEntry('ja', '考えておきます', 3, '생각해 보겠다', '사실상 완곡한 거절',
        '수락을 기대하지 마세요 — 재촉은 실례',
        ["I'll think about it",
          'In practice, a polite "no"',
          "Don't expect a yes — pushing for an answer is rude"],
        ['考えておきます', '実際には遠回しな断り', 'OKは期待しないで — 返事をせかすのは失礼'],
        ['我考虑一下', '实际上是委婉的拒绝', '别指望对方答应 — 催促答复很失礼'],
        ['我考慮一下', '實際上是委婉的拒絕', '別指望對方答應 — 催促回覆很失禮']),
    NuanceEntry('ja', '大丈夫です', 2, '괜찮다', '수락이 아니라 거절("필요 없습니다")인 경우가 많음',
        '문맥으로 Yes/No를 판별하세요',
        ["It's okay",
          'Often a refusal ("No need"), not a yes',
          'Use the context to tell yes from no'],
        ['大丈夫です', 'OKではなく断り（「必要ありません」）のことが多い', '文脈でイエスかノーかを見分けましょう'],
        ['没问题/没关系', '常常不是答应，而是拒绝（“不需要”）', '靠上下文判断是 Yes 还是 No'],
        ['沒問題/沒關係', '常常不是答應，而是拒絕（「不需要」）', '靠上下文判斷是 Yes 還是 No']),
    // ---- zh --------------------------------------------------------------
    NuanceEntry('zh', '改天请你吃饭', 2, '언젠가 밥을 사겠다', '친교 인사말(빈말)일 확률이 높음',
        '날짜가 없으면 인사로 받아들이세요',
        ["I'll treat you to a meal someday",
          'Very likely a friendly greeting, not a real plan',
          "If there's no date, take it as a greeting"],
        ['いつかご飯をおごるよ', '親しみを込めたあいさつ（社交辞令）の可能性が高い', '日にちがなければあいさつとして受け取りましょう'],
        ['改天请你吃饭', '很可能只是客套话', '没有具体日期就当作客套'],
        ['改天請你吃飯', '很可能只是客套話', '沒有具體日期就當作客套']),
    NuanceEntry('zh', '随便', 2, '아무거나', '무관심·살짝 언짢음으로 들릴 수 있음',
        '"都可以，你决定吧"가 더 부드러워요',
        ['Whatever',
          'Can sound indifferent or a little annoyed',
          '"都可以，你决定吧" sounds softer'],
        ['何でもいい', '無関心や、少し不機嫌に聞こえることも', '「都可以，你决定吧」のほうがやわらかい'],
        ['随便', '可能听起来冷淡或有点不高兴', '说“都可以，你决定吧”更委婉'],
        ['隨便', '可能聽起來冷淡或有點不高興', '說「都可以，你決定吧」比較委婉']),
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
