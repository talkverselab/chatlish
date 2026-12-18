import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 매일 대화 알림(2026-12-11 사용자 "하루에 한번 챗팅하라고 알림 설정할 수 있게").
/// 폰 안에서 예약하는 알림이라 서버를 쓰지 않는다. 기본 꺼짐 — 프로필 > 학습 설정에서 켜고 시각을 고른다.
class ReminderService extends ChangeNotifier {
  static const _onKey = 'reminder_on_v1', _minKey = 'reminder_min_v1', _id = 7001;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool on = false;
  int minutes = 20 * 60; // 하루 중 분(기본 20:00)
  bool _ready = false;

  int get hour => minutes ~/ 60;
  int get minute => minutes % 60;
  String get label => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    on = p.getBool(_onKey) ?? false;
    minutes = p.getInt(_minKey) ?? minutes;
  }

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
    } catch (_) {
      // 시간대를 못 읽으면 UTC 기준으로라도 울린다
    }
    await _plugin.initialize(
        settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
    _ready = true;
  }

  /// 알림 권한을 묻는다(처음 켤 때 한 번). 거절하면 false.
  Future<bool> _permit() async {
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return (await ios.requestPermissions(alert: true, sound: true)) ?? false;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return (await android.requestNotificationsPermission()) ?? true;
    return true;
  }

  /// 알림 권한만 묻는다(푸시 알림이 같이 쓴다).
  Future<bool> permit() async {
    await _init();
    return _permit();
  }

  /// 켜기·시각 바꾸기. title·body 는 지금 화면 언어의 글(언어를 바꾸면 다시 불러 준다). 권한이 없으면 false.
  Future<bool> enable(int min, {required String title, required String body}) async {
    await _init();
    if (!await _permit()) return false;
    minutes = min;
    on = true;
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.cancel(id: _id);
    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: at,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('daily_chat', 'Daily chat reminder', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // 매일 같은 시각
    );
    final p = await SharedPreferences.getInstance();
    await p.setBool(_onKey, true);
    await p.setInt(_minKey, minutes);
    notifyListeners();
    return true;
  }

  Future<void> disable() async {
    await _init();
    await _plugin.cancel(id: _id);
    on = false;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_onKey, false);
    notifyListeners();
  }
}

final reminder = ReminderService();
