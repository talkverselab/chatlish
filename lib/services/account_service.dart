import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_state.dart';
import '../state/progress_state.dart';
import 'chatlish_api.dart';

/// 계정(1단계, 2026-11-26) — 로그인 없는 익명 기기 계정.
///
/// 앱이 처음 켜질 때 서버(Worker `/api/account`)에서 번호와 토큰을 한 번 받아 폰에 둔다.
/// 구독과 사용 한도는 이 계정에 붙는다. 새 폰에서는 '구매 복원'이 같은 스토어 영수증을 새 계정으로 옮긴다.
/// 휴대전화 본인확인이 붙으면(2단계) 이 계정에 사람을 묶는다 — docs/HUMAN_MATCHING_DESIGN.md.
/// 앱 빌드 번호 — pubspec.yaml 의 + 뒤 숫자와 같게 올린다(빌드 도구가 FLUTTER_BUILD_NUMBER 를 주면 그 값).
const int appBuild = int.fromEnvironment('FLUTTER_BUILD_NUMBER', defaultValue: 85);

class AccountService extends ChangeNotifier {
  static const _idKey = 'account_id_v1';
  static const _tokenKey = 'account_token_v1';
  SharedPreferences? _prefs;

  String? id;

  /// 서버가 구독을 실제로 확인하는 중인가. false 면(스토어 확인 설정 전) 서버 등급으로 폰 등급을 내리지 않는다.
  bool enforced = false;
  bool founder = false; // 창립 멤버 혜택으로 chatlish+ 가 열려 있다(스토어 구독 아님)
  DateTime? proUntil;
  int reportsToday = 0;

  /// 사람 언어 교환이 열려 있는가(서버 스위치). 꺼져 있으면 탭·메뉴를 숨긴다 — AI 학습만으로 먼저 출시(2026-11-28).
  /// 마지막으로 받은 값을 폰에 두어, 다음 실행 때 깜빡임 없이 같은 화면으로 시작한다.
  bool peopleEnabled = false;
  static const _peopleKey = 'feature_people_v1';

  bool get ready => id != null;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    peopleEnabled = _prefs?.getBool(_peopleKey) ?? false;
    id = _prefs?.getString(_idKey);
    final token = _prefs?.getString(_tokenKey);
    if (id != null && token != null) {
      ChatlishApi.accountId = id;
      ChatlishApi.accountToken = token;
    } else {
      id = null;
    }
  }

  /// 계정을 삭제했다 — 앱을 다시 열기 전에는 새 계정을 만들지 않는다.
  bool deleted = false;

  Future<void> _ensure() async {
    if (ready || deleted) return;
    final r = await ChatlishApi.post('/account', {'platform': const String.fromEnvironment('SHOT_REQ').isNotEmpty ? 'test' : defaultTargetPlatform.name}  /* 화면 찍기(시뮬레이터)로 생긴 계정은 'test' — 집계에서 빼려고(2026-12-13) */,
        timeout: const Duration(seconds: 15));
    final newId = '${r['id'] ?? ''}', token = '${r['token'] ?? ''}';
    if (newId.isEmpty || token.isEmpty) return;
    await _prefs?.setString(_idKey, newId);
    await _prefs?.setString(_tokenKey, token);
    id = newId;
    ChatlishApi.accountId = newId;
    ChatlishApi.accountToken = token;
  }

  /// 계정 삭제(2026-11-27, 스토어 요건): 서버의 계정·프로필·대화·인증 결과를 지우고 이 폰의 자료도 모두 지운다. 되돌릴 수 없다.
  /// 서버 삭제가 실패하면(오프라인 등) 던진다 — 폰 자료도 지우지 않는다.
  Future<void> deleteAccount() async {
    if (ready) {
      try {
        await ChatlishApi.post('/account/delete', {}, timeout: const Duration(seconds: 20));
      } on http.ClientException catch (e) {
        if (!e.message.contains(' 401')) rethrow; // 서버에 이미 없는 계정이면 폰만 지운다
      }
    }
    deleted = true;
    id = null;
    ChatlishApi.accountId = null;
    ChatlishApi.accountToken = null;
    final p = _prefs ?? await SharedPreferences.getInstance();
    await p.clear();
    try {
      final docs = (await getApplicationDocumentsDirectory()).path;
      for (final name in ['voice', 'profile']) {
        final d = Directory('$docs/$name');
        if (d.existsSync()) await d.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// 계정이 없으면 만들고, 서버의 등급·오늘 사용량을 받아 맞춘다. 실패해도 앱은 그대로 쓴다.
  Future<void> refresh() async {
    try {
      await _ensure();
      if (!ready) return;
      // 언어 설정(2026-12-13): 모국어·배우는 언어·수준을 계정에 알린다 — 어떤 언어 쌍이 많은지 통계를 내려고. 글·이름은 보내지 않는다.
      final m = await ChatlishApi.post('/me', {
        'tz': DateTime.now().timeZoneOffset.inMinutes,
        'native': appState.nativeLang,
        'target': appState.targetLang,
        'targets': appState.targetLangs,
        'levels': {...appState.levels, appState.targetLang: appState.level},
        'dev': PlatformDispatcher.instance.locale.languageCode,
        'ob': appState.onboarded,
        'build': appBuild, // 2026-12-18 서버가 언어 교환을 새 빌드에만 열 때 본다
      },
          timeout: const Duration(seconds: 15));
      enforced = m['enforced'] == true;
      reportsToday = (m['reportsToday'] as num?)?.toInt() ?? 0;
      final f = m['features'];
      final pe = f is Map && f['people'] == true;
      if (pe != peopleEnabled) {
        peopleEnabled = pe;
        await _prefs?.setBool(_peopleKey, pe);
      }
      final pro = m['tier'] == 'pro';
      founder = pro && m['founder'] == true;
      // 창립 멤버 혜택으로 열렸던 계정은 서버 등급을 그대로 따른다 — 혜택이 끝나면 구독 확인(enforced)이 꺼져 있어도 무료로 내린다.
      final wasFounder = _prefs?.getBool('founder_was_v1') ?? false;
      if (founder && !wasFounder) await _prefs?.setBool('founder_was_v1', true);
      final exp = (m['expires'] as num?)?.toInt();
      proUntil = exp == null ? null : DateTime.fromMillisecondsSinceEpoch(exp);
      if (pro && !progress.tier.atLeast(Tier.pro)) {
        progress.upgrade(Tier.pro);
      } else if (!pro && (enforced || wasFounder) && progress.tier != Tier.free) {
        progress.upgrade(Tier.free); // 구독이 끝났다
      }
      notifyListeners();
    } catch (_) {
      // 오프라인 — 다음에 다시.
    }
  }
}

final account = AccountService();
