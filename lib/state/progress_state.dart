import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 수익 4-Tier (기획 메모 09_REVENUE_MODEL). Free는 전환 트리거로 유도한다.
enum Tier { free, basic, pro, master }

extension TierX on Tier {
  String get label => const ['Free', 'Basic', 'chatlish+', 'Master'][index];
  /// 가격(2026-11-26 사용자와 정함): 판매하는 유료 등급은 chatlish+ 하나 — 월 \$5.99 / 연 \$44.99(처음 \$3.99 안에서 \$2 올림 — GB10 한 대 비용을 벌려면 \$3.99 는 너무 쌌다). 평생 이용권은 없음.
  /// basic·master 는 예전 시험용 이름이라 팔지 않는다(저장된 값이 있으면 chatlish+ 이상으로 취급).
  String get price => const ['\$0', '\$5.99', '\$5.99', '\$5.99'][index];
  bool atLeast(Tier t) => index >= t.index;
}

/// "학습 → 사용 → 점수 → 동기" 닫힌 루프(메모 01)의 점수 상태 + Tier 게이트.
///
/// - 학습 점수: 사다리 룽 채택·메타학습 칩 등 "배우는" 행위
/// - 실전 점수: 사다리 표현을 실제 대화에서 발화했을 때 (레벨 가중)
/// SharedPreferences로 영속화 — 앱을 껐다 켜도 점수·티어·스트릭이 유지되고,
/// 날짜가 바뀌면 무료 매칭 한도가 리셋되며 연속 학습이 이어지거나 끊긴다.
class ProgressState extends ChangeNotifier {
  static const _prefsKey = 'progress_v1';
  SharedPreferences? _prefs;

  Tier tier = Tier.free;

  // 첫 실행 시드 — 리포트/프로필 그래프가 비어 보이지 않게. 이후엔 저장값 사용.
  int learnPoints = 0;
  int usePoints = 0;
  int streakDays = 1;
  final Map<String, int> usedByLevel = {'A1': 6, 'A2': 4, 'B1': 2, 'B2': 0};
  final Map<String, int> deltaUsed = {};

  int matchesToday = 0;
  String _lastActiveYmd = '';
  static const freeDailyMatches = 3; // 메모 09 Trigger 1 — 무료 1일 3명

  int get totalPoints => learnPoints + usePoints;

  /// 무료 티어의 오늘 남은 매칭 수. 유료면 -1(무제한).
  int get matchesLeft => tier == Tier.free
      ? (freeDailyMatches - matchesToday).clamp(0, freeDailyMatches)
      : -1;

  // ---- 영속화 -------------------------------------------------------------

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_prefsKey);
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        tier = Tier.values[(m['tier'] as num?)?.toInt() ?? 0];
        learnPoints = (m['learn'] as num?)?.toInt() ?? learnPoints;
        usePoints = (m['use'] as num?)?.toInt() ?? usePoints;
        streakDays = (m['streak'] as num?)?.toInt() ?? streakDays;
        matchesToday = (m['matches'] as num?)?.toInt() ?? 0;
        _lastActiveYmd = (m['lastYmd'] as String?) ?? '';
        final ubl = m['usedByLevel'];
        if (ubl is Map) {
          usedByLevel
            ..clear()
            ..addAll(ubl.map((k, v) => MapEntry('$k', (v as num).toInt())));
        }
        final du = m['deltaUsed'];
        if (du is Map) {
          deltaUsed
            ..clear()
            ..addAll(du.map((k, v) => MapEntry('$k', (v as num).toInt())));
        }
      } catch (_) {
        // 저장 포맷이 깨졌으면 시드로 새 출발.
      }
    }
    _rollDay();
    _save();
    notifyListeners();
  }

  static String _ymd(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// 날짜가 바뀌었으면: 무료 매칭 한도 리셋 + 연속 학습 갱신
  /// (어제 활동했으면 +1, 그보다 오래 쉬었으면 1로 리셋).
  void _rollDay() {
    final now = DateTime.now();
    final today = _ymd(now);
    if (_lastActiveYmd == today) return;
    if (_lastActiveYmd.isNotEmpty) {
      final yesterday = _ymd(now.subtract(const Duration(days: 1)));
      streakDays = _lastActiveYmd == yesterday ? streakDays + 1 : 1;
    }
    matchesToday = 0;
    _lastActiveYmd = today;
  }

  void _save() {
    _prefs?.setString(
        _prefsKey,
        jsonEncode({
          'tier': tier.index,
          'learn': learnPoints,
          'use': usePoints,
          'streak': streakDays,
          'matches': matchesToday,
          'lastYmd': _lastActiveYmd,
          'usedByLevel': usedByLevel,
          'deltaUsed': deltaUsed,
        }));
  }

  // ---- 상태 변이 ------------------------------------------------------------

  /// 매칭 시도. 무료 한도 초과면 false → 호출부가 업그레이드 시트를 연다.
  bool tryMatch() {
    if (tier == Tier.free && matchesToday >= freeDailyMatches) return false;
    matchesToday++;
    _save();
    notifyListeners();
    return true;
  }

  /// 학습 행위(룽 채택, 메타학습 칩) — 작은 점수.
  void awardLearn([int pts = 2]) {
    learnPoints += pts;
    _save();
    notifyListeners();
  }

  /// 사다리 표현으로 실제 발화 — 레벨 가중 실전 점수. 반환값 = 획득 점수.
  int awardUse(String level, {List<String> deltas = const []}) {
    final base = level.split('-').first;
    final pts = switch (base) {
      'A1' => 8,
      'A2' => 10,
      'B1' => 14,
      'B2' => 20,
      'B2+' => 25,
      _ => 8,
    };
    usePoints += pts;
    usedByLevel.update(base, (v) => v + 1, ifAbsent: () => 1);
    for (final d in deltas) {
      deltaUsed.update(d, (v) => v + 1, ifAbsent: () => 1);
    }
    _save();
    notifyListeners();
    return pts;
  }

  /// 메모 09 Trigger 4 — 무료 티어는 B2 이상(B2·B2+) 표현 잠금. 2026-12-11 사용자 "AI 사다리가 제일 중요한데 예시문장은 2개까지는 풀자" — 무료는 A2·B1 두 줄(11-26 의 "b1도 구독으로"를 되돌림).
  bool rungLocked(String level) {
    if (tier != Tier.free) return false;
    final base = level.split('-').first;
    return base == 'B2' || base == 'B2+';
  }

  void upgrade(Tier t) {
    tier = t;
    _save();
    notifyListeners();
  }
}

final progress = ProgressState();
