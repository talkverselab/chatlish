import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
import 'account_service.dart';
import 'chatlish_api.dart';
import 'reminder_service.dart';

/// 푸시 알림(2026-12-19 사용자 "알림들을 넣어야지 설정도").
/// 앱이 꺼져 있어도 오는 알림: 새 메시지(msg) · 받은 인사·매칭(hello) · 리포트 도착(report).
/// 토큰은 네이티브 채널(chatlish/push)로 받아 서버(/api/push/register)에 설정과 함께 올린다. 종류별 켜고 끄기는 서버가 지킨다.
class PushService extends ChangeNotifier {
  static const _ch = MethodChannel('chatlish/push');
  static const kinds = ['msg', 'hello', 'report'];
  static const _askedKey = 'push_asked_v1';
  final Map<String, bool> prefs = {'msg': true, 'hello': true, 'report': true};
  bool allowed = false; // 폰이 알림을 허용했는지(마지막으로 물었을 때)
  bool asked = false;
  String? _token;

  bool get anyOn => prefs.values.any((v) => v);

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    for (final k in kinds) {
      prefs[k] = p.getBool('push_$k') ?? true;
    }
    asked = p.getBool(_askedKey) ?? false;
    allowed = p.getBool('push_allowed') ?? false;
  }

  /// 앱을 열 때: 이미 허용받았으면 토큰을 다시 올린다(토큰은 바뀔 수 있다). 권한 창은 띄우지 않는다.
  Future<void> refresh() async {
    if (asked && allowed) await _register();
  }

  /// 권한을 묻고(처음 한 번은 시스템 창) 토큰을 올린다. 거절이면 false.
  Future<bool> enable() async {
    final ok = await reminder.permit();
    final p = await SharedPreferences.getInstance();
    asked = true;
    allowed = ok;
    await p.setBool(_askedKey, true);
    await p.setBool('push_allowed', ok);
    notifyListeners();
    if (ok) await _register();
    return ok;
  }

  Future<void> setPref(String kind, bool on) async {
    prefs[kind] = on;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('push_$kind', on);
    if (on && !allowed) {
      await enable();
    } else {
      await _register();
    }
  }

  Future<void> _register() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS) || account.id == null) return;
    try {
      await _ch.invokeMethod('channels', {
        'msg': tr('새 메시지', 'New messages', ja: '新しいメッセージ', zh: '新消息', tw: '新訊息'),
        'hello': tr('인사·매칭', 'Hellos and matches', ja: 'あいさつ・マッチ', zh: '招呼与配对', tw: '招呼與配對'),
        'report': tr('리포트 도착', 'Report ready', ja: 'レポート到着', zh: '报告已生成', tw: '報告已完成'),
      });
      _token = await _ch.invokeMethod<String>('getToken');
      if (_token == null || _token!.isEmpty) return;
      await ChatlishApi.post('/push/register', {
        'platform': Platform.isIOS ? 'ios' : 'android',
        'token': _token,
        'lang': uiLang,
        'prefs': prefs,
      }, timeout: const Duration(seconds: 15));
    } catch (_) {
      // 알림 등록 실패는 조용히 넘긴다(다음에 열 때 다시 시도)
    }
  }
}

final push = PushService();
