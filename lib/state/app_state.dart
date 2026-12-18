import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_data.dart';
import '../l10n/tr.dart';
import '../models/models.dart';
import '../services/chatlish_api.dart';

/// Lightweight global store for prototype state (onboarding choices, etc.).
///
/// SharedPreferences로 영속화 — 온보딩은 1회만 통과하고, 이후 실행은 저장된
/// 언어·목표·레벨·페르소나로 곧장 메인 셸에 진입한다.
class AppState extends ChangeNotifier {
  static const _prefsKey = 'app_state_v1';
  SharedPreferences? _prefs;

  String nativeLang = 'ko';
  String targetLang = 'en'; // 지금 보는(배우는) 언어
  /// 배우는 언어들(2026-12-12: 여러 개 고를 수 있다). 첫 칸 = 처음 고른 것, [targetLang] 은 항상 이 안에 있다.
  final List<String> targetLangs = ['en'];
  /// 언어별 수준. [level] 은 지금 보는 언어의 수준.
  final Map<String, String> levels = {};
  final Set<String> goals = {};
  String level = 'B1';
  Persona persona = Mock.personaForLang('en');
  String mbti = 'ENFP'; // AI 친구 성격(콜드스타트 한시 기능)
  String myMbti = ''; // 학습자 본인의 MBTI(온보딩에서 묻고 건너뛸 수 있다, '' = 모름)
  String myAge = ''; // 나이대 '10'~'50'(선택, 폰에만 저장 — 또래 찾기와 묶음 통계용)
  String mySex = ''; // 'F'·'M'·''(선택)
  bool segAsked = false; // 나이대 묻기 시트를 한 번 보여 줬는지
  final List<String> matchedBots = []; // 매칭된 AI 봇 id — 최근 매칭이 앞
  String _displayName = '나'; // 저장값(기본 '나')은 그대로 두고, 읽을 때만 화면 언어에 맞춘다.
  String get displayName => _displayName == '나' ? tr('나', 'Me', ja: 'わたし', zh: '我', tw: '我') : _displayName;
  set displayName(String v) => _displayName = v;
  bool onboarded = false;

  /// 번역 속도(2026-11-28): true = 빠르게(12B), false = 정확하게(27B — 무료는 하루 10개, 그 뒤로는 빠른 번역).
  bool translateFast = false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_prefsKey);
    if (raw == null) {
      // 첫 실행: 폰 언어가 한국어면 한국어 화면, 아니면 영어 화면(모국어는 온보딩에서 다시 고른다).
      final loc = PlatformDispatcher.instance.locale;
      // 번체(대만·홍콩·마카오) 폰은 tw 로.
      final dev = loc.languageCode == 'zh' && (loc.scriptCode == 'Hant' || const {'TW', 'HK', 'MO'}.contains(loc.countryCode)) ? 'tw' : loc.languageCode;
      // 지역 코드가 붙은 언어(es-mx·pt-br·fr-fr·ar-eg …)는 폰 언어·지역에 맞는 것을 고른다.
      const region = {'es': 'es-mx', 'fr': 'fr-fr', 'ar': 'ar-eg', 'tl': 'fil', 'nb': 'no'};
      var pick = dev;
      if (dev == 'pt') pick = loc.countryCode == 'PT' ? 'pt-pt' : 'pt-br';
      if (dev == 'fr' && loc.countryCode == 'CA') pick = 'fr-ca';
      if (dev == 'ar' && loc.countryCode == 'SA') pick = 'ar-sa';
      pick = Language.all.any((l) => l.code == pick) ? pick : (region[dev] ?? pick);
      nativeLang = dev == 'ko' ? 'ko' : (Language.all.any((l) => l.code == pick) ? pick : 'en');
      if (nativeLang == targetLang) targetLang = nativeLang == 'en' ? 'ko' : 'en';
      targetLangs
        ..clear()
        ..add(targetLang);
      return;
    }
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      nativeLang = (m['native'] as String?) ?? nativeLang;
      targetLang = (m['target'] as String?) ?? targetLang;
      goals
        ..clear()
        ..addAll(((m['goals'] as List?) ?? const []).cast<String>());
      level = (m['level'] as String?) ?? level;
      targetLangs
        ..clear()
        ..addAll(((m['targets'] as List?) ?? const []).cast<String>());
      if (!targetLangs.contains(targetLang)) targetLangs.insert(0, targetLang);
      levels
        ..clear()
        ..addAll(((m['levels'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v')));
      _displayName = (m['name'] as String?) ?? _displayName;
      mbti = (m['mbti'] as String?) ?? mbti;
      myMbti = (m['myMbti'] as String?) ?? '';
      myAge = (m['myAge'] as String?) ?? '';
      mySex = (m['mySex'] as String?) ?? '';
      segAsked = m['segAsked'] == true;
      ChatlishApi.segAge = myAge;
      ChatlishApi.segSex = mySex;
      matchedBots
        ..clear()
        ..addAll(((m['matchedBots'] as List?) ?? const []).cast<String>());
      onboarded = (m['onboarded'] as bool?) ?? false;
      translateFast = (m['trFast2'] as bool?) ?? false;
      final pid = m['personaId'] as String?;
      persona = Mock.personas.firstWhere(
        (p) => p.id == pid,
        orElse: () => Mock.personaForLang(targetLang),
      );
      notifyListeners();
    } catch (_) {
      // 포맷이 깨졌으면 온보딩부터 다시.
    }
  }

  void _save() {
    levels[targetLang] = level;
    _prefs?.setString(
        _prefsKey,
        jsonEncode({
          'native': nativeLang,
          'target': targetLang,
          'targets': targetLangs,
          'levels': levels,
          'goals': goals.toList(),
          'level': level,
          'name': _displayName,
          'onboarded': onboarded,
          'personaId': persona.id,
          'mbti': mbti,
          'myMbti': myMbti,
          'myAge': myAge,
          'mySex': mySex,
          'segAsked': segAsked,
          'matchedBots': matchedBots,
          'trFast2': translateFast,
        }));
  }

  void setTranslateFast(bool v) {
    translateFast = v;
    _save();
    notifyListeners();
  }

  void setNative(String c) {
    nativeLang = c;
    // 모국어는 배우는 언어가 될 수 없다.
    if (targetLangs.remove(c) && targetLangs.isEmpty) targetLangs.add(c == 'en' ? 'ko' : 'en');
    if (targetLang == c) {
      targetLang = targetLangs.first;
      level = levels[targetLang] ?? level;
    }
    _save();
    notifyListeners();
  }

  void setTarget(String c) {
    if (c != targetLang) {
      levels[targetLang] = level; // 지금 언어의 수준을 적어 두고
      level = levels[c] ?? 'A2'; // 새 언어는 적어 둔 수준, 처음이면 A2 부터
    }
    if (!targetLangs.contains(c)) targetLangs.add(c);
    targetLang = c;
    // 시험 메뉴는 학습언어를 따른다 — 언어를 바꾸면 안 맞는 시험 목표는 정리하고
    // 그 언어를 쓰는 일상대화 친구를 기본 추천으로 바꿔준다.
    final valid = Mock.goalsFor(c).map((g) => g.$1).toSet();
    goals.removeWhere((g) => !valid.contains(g));
    if (persona.id != 'coach') persona = Mock.personaForLang(c);
    _save();
    notifyListeners();
  }

  /// 온보딩: 배울 언어를 하나만 남긴다(기본으로 골라져 있던 것을 첫 선택이 바꿀 때).
  void setOnlyTarget(String c) {
    targetLangs
      ..clear()
      ..add(c);
    setTarget(c);
  }

  /// 배우는 언어에 넣거나 뺀다. 하나는 남아야 하고, 지금 보던 언어를 빼면 첫 언어로 바꾼다.
  void toggleTarget(String c) {
    if (targetLangs.contains(c)) {
      if (targetLangs.length == 1) return;
      targetLangs.remove(c);
      if (targetLang == c) return setTarget(targetLangs.first);
    } else {
      if (c == nativeLang) return;
      targetLangs.add(c);
    }
    _save();
    notifyListeners();
  }

  void toggleGoal(String g) {
    goals.contains(g) ? goals.remove(g) : goals.add(g);
    _save();
    notifyListeners();
  }

  void setLevel(String l) {
    level = l;
    _save();
    notifyListeners();
  }

  void dropMatchedBots(Iterable<String> ids) {
    final before = matchedBots.length;
    matchedBots.removeWhere(ids.contains);
    if (matchedBots.length == before) return;
    _save();
    notifyListeners();
  }

  void addMatchedBot(String id) {
    matchedBots
      ..remove(id)
      ..insert(0, id);
    _save();
    notifyListeners();
  }

  void setMyMbti(String t) {
    myMbti = t.length == 4 ? t.toUpperCase() : '';
    _save();
    notifyListeners();
  }

  void setMbti(String t) {
    mbti = t;
    _save();
    notifyListeners();
  }

  void setPersona(Persona p) {
    persona = p;
    _save();
    notifyListeners();
  }

  void setSeg(String age, String sex) {
    myAge = age;
    mySex = sex;
    segAsked = true;
    ChatlishApi.segAge = age;
    ChatlishApi.segSex = sex;
    _save();
    notifyListeners(); // 빠져 있어 고른 칸이 표시되지 않았다(눌러도 안 눌린 것처럼 보임, 2026-12-19)
  }

  /// 온보딩 마지막 단계에서 호출 — 다음 실행부터 메인 셸로 직행.
  void completeOnboarding() {
    onboarded = true;
    _save();
    notifyListeners();
  }
}

final appState = AppState();
