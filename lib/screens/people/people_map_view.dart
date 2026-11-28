import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../services/people_service.dart';
import '../../theme/app_colors.dart';
import '../paywall/upgrade_sheet.dart';
import 'person_widgets.dart';

/// 지도에서 위치별 사람 보기(성인 구역). 사람마다 핀을 찍지 않고 칸마다 사람 수를 원으로 보여 준다.
/// 지도 그림 = 우리 서버의 오픈스트리트맵 타일(회색 톤 고정 스타일). "© OpenStreetMap" 표시는 의무.
class PeopleMapView extends StatefulWidget {
  const PeopleMapView({super.key});

  @override
  State<PeopleMapView> createState() => _PeopleMapViewState();
}

class _PeopleMapViewState extends State<PeopleMapView> {
  static const _style = 'https://talkverse.uk/chatlish-map/style.json';
  MapLibreMapController? _c;
  bool _styleReady = false, _proWall = false;
  List<MapCell> _cells = [];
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
            Text('이 지역의 언어 친구 ${list.length}명', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            if (list.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('지금은 볼 수 있는 사람이 없어요')),
            for (final p in list) PersonRow(person: p),
          ],
        ),
      );
    } on PeopleError catch (e) {
      if (!mounted) return;
      if (e.limit == 'pro') {
        showUpgradeSheet(context, trigger: '다른 지역의 사람은 Pro 에서 볼 수 있어요');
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
                  onTap: () => showUpgradeSheet(context, trigger: '지도를 옮겨 다른 지역을 보는 것은 Pro 기능이에요'),
                  child: const Text('무료는 내 주변만 볼 수 있어요 — Pro 는 어느 지역이든',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.coral)),
                )
              : Text(
                  _cells.isEmpty ? '이 지역에는 아직 표시할 사람이 없어요(한 구역에 3명부터 보여요)' : '원 = 그 구역의 사람 수 · 정확한 위치는 표시하지 않아요',
                  style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        ),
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
