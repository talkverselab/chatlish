import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_state.dart';
import 'bot_repository.dart';

/// 지도에 AI 를 같이 보일지(지도 오른쪽 위 "AI 포함" 스위치). 기본 켬, 폰에 저장(`map_ai_on_v1`).
/// 다른 화면도 같은 값을 읽는다 — 바꿀 때는 [setMapAiOn].
final ValueNotifier<bool> mapAiOn = ValueNotifier<bool>(true);

const _prefKey = 'map_ai_on_v1';
final Map<String, (double, double)> _places = {};
Future<void>? _loading;

/// 스위치 값과 `assets/data/bot_places.json`(봇 id → [위도, 경도])을 한 번만 읽는다. 여러 번 불러도 된다.
Future<void> loadBotPlaces() => _loading ??= _load();

Future<void> _load() async {
  try {
    final p = await SharedPreferences.getInstance();
    mapAiOn.value = p.getBool(_prefKey) ?? true;
  } catch (_) {}
  try {
    final raw = jsonDecode(await rootBundle.loadString('assets/data/bot_places.json')) as Map<String, dynamic>;
    raw.forEach((id, v) {
      if (v is List && v.length >= 2 && v[0] is num && v[1] is num) {
        _places[id] = ((v[0] as num).toDouble(), (v[1] as num).toDouble());
      }
    });
  } catch (_) {}
}

/// 스위치를 바꾸고 폰에 저장한다.
Future<void> setMapAiOn(bool on) async {
  mapAiOn.value = on;
  try {
    (await SharedPreferences.getInstance()).setBool(_prefKey, on);
  } catch (_) {}
}

/// 봇의 "설정상 도시" 좌표(위도, 경도). 실제 위치가 아니다. 자료에 없으면 null.
(double, double)? botPlace(String botId) => _places[botId];

/// 봇 id 로 만든 고정 순서 값 — 지도를 옮겨도 고르는 순서가 바뀌지 않게.
int botOrderKey(String id) {
  var h = 0x811c9dc5;
  for (final u in id.codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// 지도·목록에 보일 수 있는 AI(친구·코치): 그 언어를 쓰고 좌표가 있는 봇, 고정 순서.
/// [lang] 을 안 주면 지금 배우는 언어. [loadBotPlaces] 가 끝난 뒤에 불러야 좌표가 있다.
List<Bot> mapAiBots([String? lang]) {
  final l = lang ?? appState.targetLang;
  final out = BotRepository.all.where((b) => b.lang == l && _places.containsKey(b.id)).toList();
  out.sort((a, b) {
    final d = botOrderKey(a.id).compareTo(botOrderKey(b.id));
    return d != 0 ? d : a.id.compareTo(b.id);
  });
  return out;
}
