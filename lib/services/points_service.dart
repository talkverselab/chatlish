import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chatlish_api.dart';
import 'reminder_service.dart';
import 'report_service.dart';

/// 포인트(2026-12-20 사용자 "리포트도 만들어주고 계속 반복하게 하고 그걸 반복을하면 포인트를줘서 다음 구독을 싸게").
/// 점수는 서버(Worker `cl_points`)가 센다 — 폰은 마지막으로 받은 값을 보여 줄 뿐이다.
///   report 리포트 받기 · redo 교정 문장 다시 하기 · cards 복습 카드 끝 · pron 발음 연습 3문장 (하루에 한 번씩, 합 50점)
///   improved 지난 약점 고침 · streak 7일 연속 (보너스)
/// 할인으로 바꾸기는 다음 빌드 — 지금은 적립만(서버 `redeem:false`).
class PointsService extends ChangeNotifier {
  static const _cacheKey = 'points_state_v1', _redoKey = 'redo_done_v1', _pronKey = 'points_pron_day_v1';
  SharedPreferences? _prefs;
  Map<String, dynamic> _s = const {};

  /// 방금 받은 점수 — 화면이 한 번 알리고 [ackEarned] 로 끈다.
  int justEarned = 0;
  void ackEarned() => justEarned = 0;

  int get balance => (_s['balance'] as num?)?.toInt() ?? 0;
  int get todayPts => (_s['todayPts'] as num?)?.toInt() ?? 0;
  int get streak => (_s['streak'] as num?)?.toInt() ?? 0;
  int get expiring => (_s['expiring'] as num?)?.toInt() ?? 0;
  int get keepDays => (_s['keepDays'] as num?)?.toInt() ?? 90;
  bool get redeem => _s['redeem'] == true;
  bool get loaded => _s.isNotEmpty;
  Map<String, int> _ints(String k, Map<String, int> d) =>
      _s[k] is Map ? {for (final e in (_s[k] as Map).entries) '${e.key}': (e.value as num).toInt()} : d;
  Map<String, int> get rules => _ints('rules', const {'report': 10, 'redo': 20, 'cards': 10, 'pron': 10});
  Map<String, int> get bonus => _ints('bonus', const {'improved': 30, 'streak': 50});
  Map<String, int> get today => _ints('today', const {});
  int ptsOf(String kind) => rules[kind] ?? bonus[kind] ?? 0;
  bool doneToday(String kind) => _day == _today && today.containsKey(kind);

  /// 할인 단계 [(포인트, 할인 %)].
  List<(int, int)> get tiers => [
        for (final t in (_s['tiers'] as List? ?? const [{'pts': 500, 'off': 20}, {'pts': 1000, 'off': 35}, {'pts': 1500, 'off': 50}]))
          if (t is Map) ((t['pts'] as num).toInt(), (t['off'] as num).toInt())
      ];

  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  String _day = ''; // _s 를 받은 날 — 날이 바뀌면 today 표시는 비운다

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    try {
      final m = jsonDecode(_prefs?.getString(_cacheKey) ?? '{}') as Map<String, dynamic>;
      _day = '${m['_day'] ?? ''}';
      _s = m;
    } catch (_) {}
  }

  void _take(Map<String, dynamic> r) {
    if (r['balance'] == null) return;
    _s = r;
    _day = _today;
    _prefs?.setString(_cacheKey, jsonEncode({...r, '_day': _day}));
    notifyListeners();
  }

  Map<String, dynamic> get _tz => {'tz': DateTime.now().timeZoneOffset.inMinutes};

  Future<void> refresh() async {
    if (ChatlishApi.accountId == null) return;
    try {
      _take(await ChatlishApi.post('/points', _tz, timeout: const Duration(seconds: 12)));
    } catch (_) {}
  }

  /// 서버에 적립을 청한다. 돌려주는 값 = 이번에 받은 점수(이미 받았거나 실패면 0).
  Future<int> earn(String kind, [Map<String, dynamic> extra = const {}]) async {
    if (ChatlishApi.accountId == null || doneToday(kind)) return 0;
    try {
      final r = await ChatlishApi.post('/points/earn', {...extra, 'kind': kind, ..._tz}, timeout: const Duration(seconds: 15));
      final got = (r['earned'] as num?)?.toInt() ?? 0;
      if (got > 0) justEarned = got;
      _take(r);
      return got;
    } catch (_) {
      return 0;
    }
  }

  // ---- 다시 해 보기: 어느 리포트를 끝냈는지(폰에만) ----
  Set<String> get _redone => (_prefs?.getStringList(_redoKey) ?? const <String>[]).toSet();
  bool redone(ConversationReport r) => _redone.contains(r.at.toIso8601String());

  /// 다시 해 볼 문장이 있는 리포트인가.
  static bool hasRedo(ConversationReport r) => redoItems(r).isNotEmpty;

  /// 다시 해 볼 문장: 교정(내 문장 → 더 좋은 말)과 말하고 싶었던 표현(모국어 → 학습 언어).
  static List<RedoItem> redoItems(ConversationReport r) => [
        for (final c in r.corrections)
          if ('${c['better'] ?? ''}'.trim().isNotEmpty) RedoItem('${c['original'] ?? ''}'.trim(), '${c['better']}'.trim(), '${c['why'] ?? ''}'.trim(), false),
        for (final w in r.wanted)
          if ('${w['target'] ?? ''}'.trim().isNotEmpty) RedoItem('${w['native'] ?? ''}'.trim(), '${w['target']}'.trim(), '${w['tip'] ?? ''}'.trim(), true),
      ];

  /// 한 리포트의 문장을 모두 다시 했다 → 표시하고 서버에 적립을 청한다. said = 내가 다시 쓴(말한) 글.
  Future<int> finishRedo(ConversationReport r, List<(String, String)> pairs) async {
    final all = [..._redone, r.at.toIso8601String()];
    await _prefs?.setStringList(_redoKey, all.length > 80 ? all.sublist(all.length - 80) : all);
    reminder.cancelRedo();
    notifyListeners();
    return earn('redo', {
      'items': [for (final (b, s) in pairs) {'better': b, 'said': s}]
    });
  }

  // ---- 발음 연습: 오늘 엄지 위(4점 이상)를 받은 문장 수 — 3개면 적립 ----
  Future<int> pronGood() async {
    final raw = (_prefs?.getString(_pronKey) ?? '').split('|');
    var n = raw.length == 2 && raw[0] == _today ? int.tryParse(raw[1]) ?? 0 : 0;
    n++;
    await _prefs?.setString(_pronKey, '$_today|$n');
    return n >= 3 ? earn('pron', {'n': n}) : 0;
  }

  /// 글 비교(서버 points.js 와 같은 규칙): 대소문자·문장부호·띄어쓰기를 빼고 글자 단위 편집 거리. 0~1.
  static final _strip = RegExp(r'''[\s.,!?;:"'“”‘’()\[\]{}…—\-–~·。、，！？；：「」『』（）《》؟،।]+''');
  static List<int> _norm(String s) => s.toLowerCase().replaceAll(_strip, '').runes.take(300).toList();
  static double similar(String a0, String b0) {
    final a = _norm(a0), b = _norm(b0);
    if (a.isEmpty || b.isEmpty) return 0;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final sub = prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
        cur[j] = [prev[j] + 1, cur[j - 1] + 1, sub].reduce((x, y) => x < y ? x : y);
      }
      prev = cur;
    }
    return 1 - prev[b.length] / (a.length > b.length ? a.length : b.length);
  }

  static const passAt = 0.85;
}

class RedoItem {
  const RedoItem(this.from, this.better, this.note, this.wanted);
  final String from; // 내가 쓴 문장(교정) 또는 모국어로 한 말(말하고 싶었던 표현)
  final String better; // 다시 말할 문장
  final String note;
  final bool wanted;
}

final points = PointsService();
