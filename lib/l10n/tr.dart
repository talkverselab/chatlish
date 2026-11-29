import '../state/app_state.dart';

/// 화면 글자 언어(2026-11-29): 모국어가 한국어면 한국어, 일본어면 일본어, 중국어(간체 zh·번체 tw)면 중국어,
/// 그 밖은 영어. 화면 문구는 `tr('한국어', 'English', ja: '日本語', zh: '简体', tw: '繁體')` 로 쓴다.
/// ja·zh·tw 가 빠진 문구는 영어로 나온다(tw 가 없으면 zh). const 위젯 안에서는 못 쓰므로 const 를 뗀다.
bool get uiKo => appState.nativeLang == 'ko';

/// 화면 언어 코드: ko · en · ja · zh · tw
String get uiLang => switch (appState.nativeLang) {
      'ko' || 'ja' || 'zh' || 'tw' => appState.nativeLang,
      _ => 'en',
    };

String tr(String ko, String en, {String? ja, String? zh, String? tw}) => switch (uiLang) {
      'ko' => ko,
      'ja' => ja ?? en,
      'zh' => zh ?? en,
      'tw' => tw ?? zh ?? en,
      _ => en,
    };
