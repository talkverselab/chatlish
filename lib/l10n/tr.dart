import 'dart:ui' show TextDirection;

import '../state/app_state.dart';
import 'tr_table.dart';

/// 화면 글자 언어(2026-11-29): 모국어가 한국어면 한국어, 일본어면 일본어, 중국어(간체 zh·번체 tw)면 중국어,
/// 그 밖은 영어. 화면 문구는 `tr('한국어', 'English', ja: '日本語', zh: '简体', tw: '繁體')` 로 쓴다.
/// ja·zh·tw 가 빠진 문구는 영어로 나온다(tw 가 없으면 zh). const 위젯 안에서는 못 쓰므로 const 를 뗀다.
bool get uiKo => appState.nativeLang == 'ko';

/// 화면 언어 코드: ko · en · ja · zh · tw + 표로 번역한 언어([trTable] 의 키 — ar de el es fa fil fr hi hu id it pl pt ru th tr vi, 2026-12-10 · kk km lo mn ms my nl uz, 2026-12-13).
/// 모국어 코드의 지역 꼬리(es-mx, pt-br, fr-ca, ar-eg …)는 떼고 본다.
String get uiLang {
  final n = appState.nativeLang;
  if (n == 'ko' || n == 'ja' || n == 'zh' || n == 'tw') return n;
  final base = n.split('-').first;
  return trTable.containsKey(base) ? base : 'en';
}

/// 오른쪽에서 왼쪽으로 쓰는 화면 언어.
bool get uiRtl => uiLang == 'ar' || uiLang == 'fa';

/// [x] = 변수가 든 문구의 언어별 글(tools/l10n_build.py 가 넣는다). 그 밖의 문구는 영어 글로 [trTable] 에서 찾는다.
String tr(String ko, String en, {String? ja, String? zh, String? tw, Map<String, String>? x}) => switch (uiLang) {
      'ko' => ko,
      'en' => en,
      'ja' => ja ?? en,
      'zh' => zh ?? en,
      'tw' => tw ?? zh ?? en,
      final l => x?[l] ?? trTable[l]?[en] ?? en,
    };

/// 글 자체의 방향(대화 글은 화면 언어와 다를 수 있다): 아랍·히브리 글자가 먼저 나오면 오른쪽→왼쪽.
TextDirection textDirOf(String s) {
  for (final r in s.runes) {
    if ((r >= 0x0590 && r <= 0x08FF) || (r >= 0xFB1D && r <= 0xFEFC)) return TextDirection.rtl;
    if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A) || r >= 0x00C0) return TextDirection.ltr;
  }
  return TextDirection.ltr;
}
