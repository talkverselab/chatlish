import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_data.dart';
import '../l10n/tr.dart';
import '../models/models.dart';

/// Lightweight global store for prototype state (onboarding choices, etc.).
///
/// SharedPreferences로 영속화 — 온보딩은 1회만 통과하고, 이후 실행은 저장된
/// 언어·목표·레벨·페르소나로 곧장 메인 셸에 진입한다.
class AppState extends ChangeNotifier {
  static const _prefsKey = 'app_state_v1';
  SharedPreferences? _prefs;

  String nativeLang = 'ko';
  String targetLang = 'en';
  final Set<String> goals = {};
  String level = 'B1';
  Persona persona = Mock.personaForLang('en');
  String mbti = 'ENFP'; // AI 친구 성격(콜드스타트 한시 기능)
  String myMbti = ''; // 학습자 본인의 MBTI(온보딩에서 묻고 건너뛸 수 있다, '' = 모름)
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
      _displayName = (m['name'] as String?) ?? _displayName;
      mbti = (m['mbti'] as String?) ?? mbti;
      myMbti = (m['myMbti'] as String?) ?? '';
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
    _prefs?.setString(
        _prefsKey,
        jsonEncode({
          'native': nativeLang,
          'target': targetLang,
          'goals': goals.toList(),
          'level': level,
          'name': _displayName,
          'onboarded': onboarded,
          'personaId': persona.id,
          'mbti': mbti,
          'myMbti': myMbti,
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
    _save();
    notifyListeners();
  }

  void setTarget(String c) {
    targetLang = c;
    // 시험 메뉴는 학습언어를 따른다 — 언어를 바꾸면 안 맞는 시험 목표는 정리하고
    // 그 언어를 쓰는 일상대화 친구를 기본 추천으로 바꿔준다.
    final valid = Mock.goalsFor(c).map((g) => g.$1).toSet();
    goals.removeWhere((g) => !valid.contains(g));
    if (persona.id != 'coach') persona = Mock.personaForLang(c);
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

  /// 온보딩 마지막 단계에서 호출 — 다음 실행부터 메인 셸로 직행.
  void completeOnboarding() {
    onboarded = true;
    _save();
    notifyListeners();
  }
}

final appState = AppState();
