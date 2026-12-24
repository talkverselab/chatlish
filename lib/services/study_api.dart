import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_state.dart';
import '../state/progress_state.dart';
import 'chatlish_api.dart';

/// 자산(코치 단원·글감)을 쓰는 서버 기능의 앱 쪽 창구(2026-12-25 자산화 10일차).
///   /api/drill         약점 코드 → 처방 문제
///   /api/prep          대화 전 준비 카드(상대 관심사에 맞는 단원에서 써 볼 표현)
///   /api/diary/prompts 글감 · /api/diary/correct 일기 교정(글은 서버에 저장하지 않는다)
class StudyApi {
  StudyApi._();
  static bool get _pro => progress.tier.atLeast(Tier.pro);

  static Future<List<Map<String, dynamic>>> drill(String lang, String level, List<String> codes, {String seed = '', int n = 5}) async {
    final d = await ChatlishApi.post('/drill', {'lang': lang, 'level': level, 'wk': codes, 'n': n, 'seed': seed, 'pro': _pro}, timeout: const Duration(seconds: 15));
    return [for (final x in (d['items'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
  }

  static final Map<String, Map<String, dynamic>> _prepCache = {};

  /// 맞는 단원이 없거나 실패하면 null — 카드를 안 보여 주면 된다.
  static Future<Map<String, dynamic>?> prep(String botId, String lang, String level) async {
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final key = '$botId|$lang|$level|$day';
    if (_prepCache.containsKey(key)) return _prepCache[key];
    try {
      final d = await ChatlishApi.post('/prep', {'lang': lang, 'level': level, 'bot': botId, 'seed': '$botId:$day', 'pro': _pro}, timeout: const Duration(seconds: 8));
      if ('${d['pt'] ?? ''}'.isEmpty) return null;
      return _prepCache[key] = d;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> diaryPrompts(String lang, String level, {String seed = '', List<String> done = const []}) =>
      ChatlishApi.post('/diary/prompts', {'lang': lang, 'level': level, 'seed': seed, 'n': 3, 'done': done, 'pro': _pro}, timeout: const Duration(seconds: 12));

  /// 던지는 것: ChatlishApi 의 ClientException(메시지에 상태 번호 — 402 무료 한도, 429 구독 한도, 422 다른 언어, 400 너무 짧음·김).
  static Future<Map<String, dynamic>> diaryCorrect(String lang, String level, String text, {String? prompt}) => ChatlishApi.post(
      '/diary/correct', {'lang': lang, 'native': appState.nativeLang, 'level': level, 'text': text, if (prompt != null) 'prompt': prompt, 'pro': _pro},
      timeout: const Duration(seconds: 110));
}

/// 지난 일기 — 폰에만 둔다(언어마다 최근 30편). 서버에는 아무것도 남지 않는다.
class DiaryStore {
  DiaryStore._();
  static const _max = 30;
  static String _k(String lang) => 'diary_v1_$lang';

  static Future<List<Map<String, dynamic>>> list(String lang) async {
    final p = await SharedPreferences.getInstance();
    return [for (final s in p.getStringList(_k(lang)) ?? const <String>[]) Map<String, dynamic>.from(jsonDecode(s) as Map)];
  }

  static Future<void> add(String lang, String text, Map<String, dynamic> result, {String? promptId, String? title}) async {
    final p = await SharedPreferences.getInstance();
    final cur = p.getStringList(_k(lang)) ?? <String>[];
    cur.insert(0, jsonEncode({'t': DateTime.now().millisecondsSinceEpoch, 'text': text, 'r': result, 'prompt': promptId, 'title': title}));
    await p.setStringList(_k(lang), cur.take(_max).toList());
  }

  static Future<List<String>> donePrompts(String lang) async =>
      [for (final e in await list(lang)) if (e['prompt'] != null) '${e['prompt']}'];
}
