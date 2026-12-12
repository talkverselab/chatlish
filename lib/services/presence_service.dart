import 'dart:async';

import 'package:flutter/widgets.dart';

import 'chatlish_api.dart';

/// 머문 시간: 앱이 화면에 떠 있는 동안의 초를 모아 서버의 날짜별 합계에 더한다(계정·날짜별 `sec`, 연 횟수 `open`).
/// 어느 화면을 봤는지·무엇을 썼는지는 보내지 않는다. 폰에 쌓아 두지 않고 1분마다, 그리고 앱이 뒤로 갈 때 보낸다.
/// 실패한 몫은 메모리에만 들고 있다가 다음에 같이 보낸다.
class PresenceService with WidgetsBindingObserver {
  static const _againAfter = Duration(minutes: 10); // 이만큼 떠나 있다 돌아오면 새로 연 것으로 센다
  DateTime? _since; // 화면에 떠 있기 시작한 때(뒤에 있으면 null)
  DateTime? _left;
  int _sec = 0, _open = 0;
  bool _busy = false;
  Timer? _timer;

  void start() {
    WidgetsBinding.instance.addObserver(this);
    _open = 1;
    _fore();
  }

  void _fore() {
    _since ??= DateTime.now();
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) => _flush());
  }

  void _collect() {
    final s = _since;
    if (s == null) return;
    final now = DateTime.now();
    final d = now.difference(s).inSeconds;
    if (d > 0 && d < 3600) _sec += d; // 시계가 바뀌었을 때의 엉뚱한 값은 버린다
    if (d != 0) _since = now;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final l = _left;
      if (l != null && DateTime.now().difference(l) >= _againAfter) _open++;
      _left = null;
      _fore();
    } else if (_since != null) {
      _collect();
      _since = null;
      _left = DateTime.now();
      _timer?.cancel();
      _timer = null;
      _flush();
    }
  }

  Future<void> _flush() async {
    _collect();
    if (_busy || ChatlishApi.accountId == null || (_sec < 5 && _open == 0)) return;
    final sec = _sec > 600 ? 600 : _sec, open = _open;
    _busy = true;
    try {
      await ChatlishApi.post('/event',
          {'kind': 'stay', 'sec': sec, 'open': open, 'tz': DateTime.now().timeZoneOffset.inMinutes},
          timeout: const Duration(seconds: 10));
      _sec -= sec;
      _open -= open;
    } catch (_) {
      if (_sec > 3600) _sec = 3600; // 오래 못 보냈으면 한 시간치만 들고 있는다
    } finally {
      _busy = false;
    }
  }
}

final presence = PresenceService();
