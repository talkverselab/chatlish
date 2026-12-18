import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../data/bot_repository.dart';
import '../../l10n/tr.dart';
import '../../services/people_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/two_pane.dart';
import '../discover/discover_screen.dart' show botChatRoom;
import '../paywall/upgrade_sheet.dart';
import 'person_widgets.dart';

/// 지도에서 위치별 사람 보기(성인 구역). 사람마다 핀을 찍지 않고 칸마다 사람 수를 원으로 보여 준다.
/// 지도 그림 = 우리 서버의 오픈스트리트맵 타일(회색 톤 고정 스타일). "© OpenStreetMap" 표시는 의무.
class PeopleMapView extends StatefulWidget {
  const PeopleMapView({super.key, this.onNeedsLocation});
  final VoidCallback? onNeedsLocation;

  @override
  State<PeopleMapView> createState() => _PeopleMapViewState();
}

class _PeopleMapViewState extends State<PeopleMapView> {
  static const _style = 'https://talkverse.uk/chatlish-map/style.json';
  MapLibreMapController? _c;
  bool _styleReady = false, _proWall = false;
  List<MapCell> _cells = [];
  late final List<Bot> _bots = [
    ...BotRepository.all.where((b) => b.isCoach && b.lang == appState.targetLang),
    ...BotRepository.all.where((b) => !b.isCoach && b.lang == appState.targetLang).take(6),
  ].take(10).toList();
  Timer? _debounce;
  late final LatLng _home = people.lastFix == null ? const LatLng(37.5665, 126.9780) : LatLng(people.lastFix!.lat, people.lastFix!.lng);

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Map<String, dynamic> _geo() => {
        'type': 'FeatureCollection',
        'features': [
          for (final c in _cells)
            {
              'type': 'Feature',
              'geometry': {
                'type': 'Point',
                'coordinates': [c.lng, c.lat],
              },
              'properties': {'n': c.n, 'label': '${c.n}', 'r': 16 + math.min(22.0, math.sqrt(c.n) * 3.2)},
            },
        ],
      };

  Future<void> _onStyle() async {
    final c = _c;
    if (c == null) return;
    await c.addGeoJsonSource('people', _geo());
    await c.addCircleLayer(
        'people',
        'people-circle',
        const CircleLayerProperties(
          circleColor: '#11B5A6',
          circleOpacity: 0.86,
          circleRadius: ['get', 'r'],
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 2,
        ));
    await c.addSymbolLayer(
        'people',
        'people-count',
        const SymbolLayerProperties(
          textField: ['get', 'label'],
          textFont: ['NotoSans-Medium'],
          textSize: 13,
          textColor: '#FFFFFF',
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ));
    // 내 위치(대략) 표시 — 코랄 점.
    if (people.lastFix != null) {
      await c.addGeoJsonSource('me', {
        'type': 'FeatureCollection',
        'features': [
          {
            'type': 'Feature',
            'geometry': {
              'type': 'Point',
              'coordinates': [_home.longitude, _home.latitude],
            },
            'properties': <String, dynamic>{},
          },
        ],
      });
      await c.addCircleLayer('me', 'me-dot',
          const CircleLayerProperties(circleColor: '#FF4D6D', circleRadius: 6, circleStrokeColor: '#FFFFFF', circleStrokeWidth: 2.5));
    }
    _styleReady = true;
    _load();
  }

  void _idle() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _load);
  }

  Future<void> _load() async {
    final c = _c;
    if (c == null || !_styleReady) return;
    final cam = c.cameraPosition;
    final t = cam?.target ?? _home;
    try {
      final cells = await people.mapCells(t.latitude, t.longitude, cam?.zoom ?? 11);
      if (!mounted) return;
      setState(() {
        _cells = cells;
        _proWall = false;
      });
    } on PeopleError catch (e) {
      if (!mounted) return;
      if (e.limit == 'location') return widget.onNeedsLocation?.call();
      setState(() {
        _cells = [];
        _proWall = e.limit == 'pro'; // 무료는 내 주변만
      });
    }
    await c.setGeoJsonSource('people', _geo());
  }

  /// 원을 누르면 그 칸의 사람들. 지도 누름 좌표에서 가장 가까운 원을 찾는다.
  Future<void> _tap(math.Point<double> point, LatLng at) async {
    final zoom = _c?.cameraPosition?.zoom ?? 11;
    final degPerPx = 360 / (512 * math.pow(2, zoom));
    MapCell? best;
    var bestD = double.infinity;
    for (final c in _cells) {
      final dx = (c.lng - at.longitude) * math.cos(at.latitude * math.pi / 180), dy = c.lat - at.latitude;
      final d = math.sqrt(dx * dx + dy * dy) / degPerPx;
      if (d < 44 && d < bestD) {
        best = c;
        bestD = d;
      }
    }
    if (best == null) return;
    try {
      final list = await people.cellPeople(best.cell, at.latitude, at.longitude);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text(
                tr('이 지역의 언어 친구 ${list.length}명', '${list.length} language ${list.length == 1 ? 'partner' : 'partners'} in this area',
                    ja: 'この地域の言語パートナー ${list.length}人', zh: '该地区的语伴 ${list.length}人', tw: '此地區的語伴 ${list.length}人'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            if (list.isEmpty)
              Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(tr('지금은 볼 수 있는 사람이 없어요', 'No one to show right now',
                      ja: '今は表示できる人がいません', zh: '暂时没有可查看的人', tw: '暫時沒有可查看的人'))),
            for (final p in list) PersonRow(person: p),
          ],
        ),
      );
    } on PeopleError catch (e) {
      if (!mounted) return;
      if (e.limit == 'pro') {
        showUpgradeSheet(context, trigger: tr('다른 지역의 사람은 chatlish+ 에서 볼 수 있어요', 'People in other areas are available with chatlish+',
                ja: '他の地域の人はchatlish+で見られます', zh: '其他地区的人需 chatlish+ 才能查看', tw: '其他地區的人需 chatlish+ 才能查看'));
      } else {
        toast(context, e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      MapLibreMap(
        styleString: _style,
        initialCameraPosition: CameraPosition(target: _home, zoom: 10.5),
        minMaxZoomPreference: const MinMaxZoomPreference(2, 14),
        trackCameraPosition: true,
        rotateGesturesEnabled: false,
        tiltGesturesEnabled: false,
        compassEnabled: false,
        attributionEnabled: false,
        onMapCreated: (c) => _c = c,
        onStyleLoadedCallback: _onStyle,
        onCameraIdle: _idle,
        onMapClick: _tap,
      ),
      Positioned(
        right: 8,
        bottom: 6,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: Colors.white70, borderRadius: BorderRadius.circular(6)),
          child: const Text('© OpenStreetMap', style: TextStyle(fontSize: 10.5, color: AppColors.inkSoft)),
        ),
      ),
      Positioned(
        left: 12,
        right: 12,
        top: 10,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(12)),
          child: _proWall
              ? GestureDetector(
                  onTap: () => showUpgradeSheet(context, trigger: tr('지도를 옮겨 다른 지역을 보는 것은 chatlish+ 기능이에요', 'Moving the map to see other areas is a chatlish+ feature',
                          ja: '地図を動かして他の地域を見るのはchatlish+機能です', zh: '移动地图查看其他地区是 chatlish+ 功能', tw: '移動地圖查看其他地區是 chatlish+ 功能')),
                  child: Text(
                      tr('무료는 내 주변만 볼 수 있어요 — chatlish+ 는 어느 지역이든', 'Free shows only your area — chatlish+ shows anywhere',
                          ja: '無料は自分の周辺のみ — chatlish+ならどの地域でも', zh: '免费版只能看你附近 — chatlish+ 可看任何地区', tw: '免費版只能看你附近 — chatlish+ 可看任何地區'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.coral)),
                )
              : Text(
                  _cells.isEmpty
                      ? tr('이 지역에는 아직 표시할 사람이 없어요', 'No one to show in this area yet',
                          ja: 'この地域にはまだ表示できる人がいません',
                          zh: '该地区暂时没有可显示的人',
                          tw: '此地區暫時沒有可顯示的人')
                      : tr('원 = 그 구역의 사람 수 · 정확한 위치는 표시하지 않아요', 'Circle = number of people in that zone · Exact locations are never shown',
                          ja: '円 = その区画の人数 · 正確な位置は表示しません', zh: '圆圈 = 该区域的人数 · 不显示精确位置', tw: '圓圈 = 該區域的人數 · 不顯示精確位置'),
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        ),
      ),
      // 사람이 아직 없는 지역: AI 코치·친구를 아래에 띄운다(2026-12-19 사용자 "ai 코치좀 임시로 띄어보자"). 어디서나 AI 표시.
      if (_cells.isEmpty && !_proWall && _bots.isNotEmpty)
        Positioned(
          left: 0,
          right: 0,
          bottom: 28,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Container(
              margin: const EdgeInsets.only(left: 12, bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(10)),
              child: Text(tr('사람이 모일 때까지 AI 코치와 연습해 보세요', 'Practice with an AI coach until more people join',
                      ja: '人が集まるまでAIコーチと練習しましょう', zh: '在更多人加入之前，先和 AI 教练练习吧', tw: '在更多人加入之前，先和 AI 教練練習吧'),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
            ),
            SizedBox(
              height: 74,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(left: 12, right: 64),
                itemCount: _bots.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final b = _bots[i];
                  return GestureDetector(
                    onTap: () => openScreen(context, (_) => botChatRoom(b)),
                    child: Container(
                      width: 210,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2))]),
                      child: Row(children: [
                        BotAvatar(botId: b.id, size: 50),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(b.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                            Text(b.isCoach ? '${tr('AI 코치', 'AI coach', ja: 'AIコーチ', zh: 'AI教练', tw: 'AI教練')} · ${b.job}' : '${tr('AI 친구', 'AI friend', ja: 'AIフレンド', zh: 'AI朋友', tw: 'AI朋友')} · ${b.city}',
                                maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, height: 1.25, color: AppColors.inkSoft)),
                          ]),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      Positioned(
        right: 12,
        bottom: 34,
        child: FloatingActionButton.small(
          heroTag: 'people_map_home',
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          onPressed: () => _c?.animateCamera(CameraUpdate.newLatLngZoom(_home, 10.5)),
          child: const Icon(Icons.my_location_rounded, size: 20),
        ),
      ),
    ]);
  }
}
