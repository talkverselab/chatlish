import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../data/bot_places.dart';
import '../../data/bot_repository.dart';
import '../../data/persona_tags.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/people_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/two_pane.dart';
import '../../widgets/ui_kit.dart' show Tag;
import '../discover/discover_screen.dart' show botChatRoom;
import '../paywall/upgrade_sheet.dart';
import 'person_widgets.dart';

/// 지도에 올린 AI 한 명(좌표 = 설정상 도시, 실제 위치가 아니다).
class _AiSpot {
  const _AiSpot(this.bot, this.lat, this.lng);
  final Bot bot;
  final double lat, lng;
}

/// 지도에서 위치별 사람 보기(성인 구역). 사람마다 핀을 찍지 않고 칸마다 사람 수를 원으로 보여 준다.
/// AI 친구·코치는 얼굴이 든 보라 점선 원 + "AI" 표시로 따로 그린다(사람 = 청록 실선 원 + 숫자) — 둘이 헷갈리지 않게.
/// 지도 그림 = 우리 서버의 오픈스트리트맵 타일(회색 톤 고정 스타일). "© OpenStreetMap" 표시는 의무.
class PeopleMapView extends StatefulWidget {
  const PeopleMapView({super.key, this.onNeedsLocation});
  final VoidCallback? onNeedsLocation;

  @override
  State<PeopleMapView> createState() => _PeopleMapViewState();
}

class _PeopleMapViewState extends State<PeopleMapView> {
  static const _style = 'https://talkverse.uk/chatlish-map/style.json';
  static const _aiSize = 56.0; // AI 표식 그림 한 변(논리 픽셀) — 얼굴 지름 42
  static const _emptyGeo = <String, dynamic>{'type': 'FeatureCollection', 'features': <dynamic>[]};

  /// 봇 id → 만들어 둔 표식 그림(PNG). 앱이 켜져 있는 동안 다시 받지 않는다. 얼굴을 못 받은 것은 넣지 않는다(다음에 다시 시도).
  static final Map<String, Uint8List> _faceCache = {};

  MapLibreMapController? _c;
  bool _styleReady = false, _proWall = false;
  List<MapCell> _cells = [];
  Timer? _debounce;
  late final LatLng _home = people.lastFix == null ? const LatLng(37.5665, 126.9780) : LatLng(people.lastFix!.lat, people.lastFix!.lng);

  // AI
  List<_AiSpot> _pool = []; // 배우는 언어의 AI 전부(고르는 순서대로)
  String _poolLang = '';
  List<_AiSpot> _shown = []; // 지금 지도에 그린 AI
  final Set<String> _images = {}; // 이 스타일에 넣은 그림 이름
  int _peopleInView = 0, _aiInView = 0, _aiSeq = 0;
  double _dpr = 3;

  @override
  void initState() {
    super.initState();
    mapAiOn.addListener(_aiSwitched);
    loadBotPlaces().then((_) {
      if (mounted) _refreshAi();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 4.0);
  }

  @override
  void dispose() {
    mapAiOn.removeListener(_aiSwitched);
    _debounce?.cancel();
    super.dispose();
  }

  void _aiSwitched() {
    if (!mounted) return;
    setState(() {});
    _refreshAi();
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

  Map<String, dynamic> _aiGeo() => {
        'type': 'FeatureCollection',
        'features': [
          for (final s in _shown)
            {
              'type': 'Feature',
              'geometry': {
                'type': 'Point',
                'coordinates': [s.lng, s.lat],
              },
              'properties': {'id': s.bot.id, 'icon': 'ai-${s.bot.id}'},
            },
        ],
      };

  Future<void> _onStyle() async {
    final c = _c;
    if (c == null) return;
    _images.clear();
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
    // AI — 얼굴 그림(보라 점선 테두리 + AI 표시)을 기호로.
    await c.addGeoJsonSource('ai', _emptyGeo);
    await c.addSymbolLayer(
        'ai',
        'ai-face',
        const SymbolLayerProperties(
          iconImage: ['get', 'icon'],
          iconSize: 1.0,
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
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
    _refreshAi(); // AI 는 서버에 묻지 않으니 바로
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
    _refreshAi();
  }

  // ───────────────────────── AI 표식 ─────────────────────────

  /// 화면 픽셀 거리(대략). 지도 확대 단계의 1픽셀이 몇 도인지로 셈한다.
  double _px(double lat1, double lng1, double lat2, double lng2, double zoom) {
    final degPerPx = 360 / (512 * math.pow(2, zoom));
    var dx = (lng1 - lng2).abs();
    if (dx > 180) dx = 360 - dx;
    final cos = math.max(0.2, math.cos(lat1 * math.pi / 180));
    final dy = (lat1 - lat2) / cos;
    return math.sqrt(dx * dx + dy * dy) / degPerPx;
  }

  bool _inside(LatLngBounds b, double lat, double lng) {
    if (lat < b.southwest.latitude || lat > b.northeast.latitude) return false;
    final w = b.southwest.longitude, e = b.northeast.longitude;
    if (e - w >= 360) return true;
    return w <= e ? (lng >= w && lng <= e) : (lng >= w || lng <= e);
  }

  /// 배우는 언어의 AI 목록. 내 관심사와 겹치는 AI 를 앞에, 그 안에서는 id 로 정한 고정 순서.
  void _buildPool() {
    final lang = appState.targetLang;
    final mine = (people.me?.interests ?? const <String>[]).toSet();
    final bots = mapAiBots(lang); // 이미 고정 순서
    final score = <String, int>{
      for (final b in bots) b.id: mine.isEmpty ? 0 : PersonaTags.of(b.id).where(mine.contains).length,
    };
    final idx = <String, int>{for (var i = 0; i < bots.length; i++) bots[i].id: i};
    bots.sort((a, b) {
      final d = score[b.id]!.compareTo(score[a.id]!);
      return d != 0 ? d : idx[a.id]!.compareTo(idx[b.id]!);
    });
    _pool = [
      for (final b in bots)
        if (botPlace(b.id) case final p?) _AiSpot(b, p.$1, p.$2),
    ];
    _poolLang = lang;
  }

  /// 보이는 범위의 AI 를 골라 그린다. 사람이 5명 이상 보이면 4명까지, 20명 이상이면 그리지 않는다(수만 센다).
  Future<void> _refreshAi() async {
    final c = _c;
    if (c == null || !_styleReady) return;
    final seq = ++_aiSeq;
    LatLngBounds? vb;
    try {
      vb = await c.getVisibleRegion();
    } catch (_) {}
    if (!mounted || seq != _aiSeq) return;

    final peopleN = vb == null
        ? _cells.fold<int>(0, (a, x) => a + x.n)
        : _cells.where((x) => _inside(vb!, x.lat, x.lng)).fold<int>(0, (a, x) => a + x.n);

    var picked = <_AiSpot>[];
    var aiN = 0;
    if (mapAiOn.value && vb != null) {
      if (_poolLang != appState.targetLang || _pool.isEmpty) _buildPool();
      final inView = _pool.where((s) => _inside(vb!, s.lat, s.lng)).toList();
      aiN = inView.length;
      final cap = peopleN >= 20 ? 0 : (peopleN >= 5 ? 4 : 8);
      final zoom = c.cameraPosition?.zoom ?? 10.5;
      for (final s in inView) {
        if (picked.length >= cap) break;
        // 서로, 그리고 사람 원과 겹치지 않게.
        if (picked.any((o) => _px(s.lat, s.lng, o.lat, o.lng, zoom) < 58)) continue;
        if (_cells.any((p) => _px(s.lat, s.lng, p.lat, p.lng, zoom) < 54)) continue;
        picked.add(s);
      }
    }

    // 그림을 먼저 넣고 나서 점을 찍는다(그림 없는 기호는 보이지 않는다).
    await Future.wait([
      for (final s in picked)
        if (!_images.contains('ai-${s.bot.id}')) _addFace(c, s.bot),
    ]);
    if (!mounted || seq != _aiSeq) return;
    _shown = picked.where((s) => _images.contains('ai-${s.bot.id}')).toList();
    try {
      await c.setGeoJsonSource('ai', _aiGeo());
    } catch (_) {}
    if (!mounted || seq != _aiSeq) return;
    if (peopleN != _peopleInView || aiN != _aiInView) {
      setState(() {
        _peopleInView = peopleN;
        _aiInView = aiN;
      });
    }
  }

  Future<void> _addFace(MapLibreMapController c, Bot b) async {
    final name = 'ai-${b.id}';
    try {
      var bytes = _faceCache[b.id];
      if (bytes == null) {
        final face = await _download(b.id);
        bytes = await _compose(b, face, _dpr);
        if (face != null) _faceCache[b.id] = bytes;
      }
      if (c != _c) return;
      await c.addImage(name, bytes);
      _images.add(name);
    } catch (_) {}
  }

  Future<ui.Image?> _download(String id) async {
    try {
      final r = await http.get(Uri.parse(BotAvatar.url(id))).timeout(const Duration(seconds: 6));
      if (r.statusCode != 200 || r.bodyBytes.isEmpty) return null;
      final codec = await ui.instantiateImageCodec(r.bodyBytes, targetWidth: (44 * _dpr).round());
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }

  /// 표식 한 장: 흰 바탕 원 + 보라 점선 테두리 + 얼굴(없으면 연보라 원에 이름 첫 글자) + 오른쪽 아래 "AI".
  static Future<Uint8List> _compose(Bot b, ui.Image? face, double k) async {
    const purple = AppColors.purple;
    final rec = ui.PictureRecorder();
    final cv = Canvas(rec)..scale(k);
    const center = Offset(_aiSize / 2, _aiSize / 2);
    const faceR = 21.0;
    cv.drawCircle(center.translate(0, 1), 26.5, Paint()..color = const Color(0x33000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    cv.drawCircle(center, 26.5, Paint()..color = Colors.white);
    // 점선 테두리
    final ring = Paint()
      ..color = purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    const dashes = 16;
    const step = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      cv.drawArc(Rect.fromCircle(center: center, radius: 24.6), i * step, step * 0.52, false, ring);
    }
    // 얼굴
    final faceRect = Rect.fromCircle(center: center, radius: faceR);
    cv.save();
    cv.clipPath(Path()..addOval(faceRect));
    if (face != null) {
      final w = face.width.toDouble(), h = face.height.toDouble(), s = math.min(w, h);
      final src = Rect.fromLTWH((w - s) / 2, (h - s) / 2, s, s);
      cv.drawImageRect(face, src, faceRect, Paint()..filterQuality = FilterQuality.medium);
    } else {
      cv.drawRect(faceRect, Paint()..color = AppColors.purpleSoft);
      final letter = b.name.isEmpty ? 'A' : String.fromCharCodes(b.name.runes.take(1)).toUpperCase();
      final tp = TextPainter(
        text: TextSpan(text: letter, style: const TextStyle(fontSize: 20, height: 1, fontWeight: FontWeight.w800, color: purple)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(cv, center - Offset(tp.width / 2, tp.height / 2));
    }
    cv.restore();
    // AI 표시
    final badge = RRect.fromRectAndRadius(const Rect.fromLTWH(_aiSize - 24, _aiSize - 16, 23, 15), const Radius.circular(7.5));
    cv.drawRRect(badge.inflate(1.5), Paint()..color = Colors.white);
    cv.drawRRect(badge, Paint()..color = purple);
    final ai = TextPainter(
      text: const TextSpan(text: 'AI', style: TextStyle(fontSize: 9.5, height: 1, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.3)),
      textDirection: TextDirection.ltr,
    )..layout();
    ai.paint(cv, badge.center - Offset(ai.width / 2, ai.height / 2));

    final px = (_aiSize * k).round();
    final img = await rec.endRecording().toImage(px, px);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  /// AI 원을 누르면 뜨는 카드. 나이·성별은 보이지 않는다. 도시는 설정일 뿐 위치가 아니다.
  void _showAi(Bot b) {
    final tags = PersonaTags.labelsOf(b).take(3).toList();
    final where = b.city.isNotEmpty ? b.city : b.country;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: AppColors.purpleSoft, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.smart_toy_outlined, size: 17, color: AppColors.purple),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      tr('AI 연습 상대예요. 실제 사람이 아닙니다', 'This is an AI practice partner, not a real person',
                          ja: 'AIの練習相手です。実在の人ではありません', zh: '这是 AI 练习伙伴，不是真人', tw: '這是 AI 練習夥伴，不是真人'),
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.purple)),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              BotAvatar(botId: b.id, size: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${b.name} · AI', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 3),
                  if (where.isNotEmpty)
                    Text(
                        tr('AI · $where 설정 (실제 위치가 아니에요)', 'AI · set in $where (not a real location)',
                            ja: 'AI · $whereという設定（実際の位置ではありません）', zh: 'AI · 设定在$where（并非真实位置）', tw: 'AI · 設定在$where（並非真實位置）'),
                        style: const TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.inkSoft)),
                  const SizedBox(height: 2),
                  Text(
                      tr('쓰는 언어 · ${Language.byCode(b.lang).native}', 'Speaks · ${Language.byCode(b.lang).native}',
                          ja: '話す言語 · ${Language.byCode(b.lang).native}', zh: '使用语言 · ${Language.byCode(b.lang).native}', tw: '使用語言 · ${Language.byCode(b.lang).native}'),
                      style: const TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.inkSoft)),
                  if (b.isCoach && b.job.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(b.job, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.3, color: AppColors.inkSoft)),
                  ],
                ]),
              ),
            ]),
            if (tags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 6, runSpacing: 6, children: [for (final t in tags) Tag(text: '#$t', color: AppColors.purple)]),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.purple, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  if (mounted) openScreen(context, (_) => botChatRoom(b));
                },
                child: Text(tr('바로 대화', 'Chat now', ja: 'すぐ話す', zh: '马上聊天', tw: '馬上聊天'), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// 배우는 언어의 AI 들이 "사는" 곳 전체가 보이게 지도를 옮긴다.
  void _goToAi() {
    if (_poolLang != appState.targetLang || _pool.isEmpty) _buildPool();
    final c = _c;
    if (c == null || _pool.isEmpty) return;
    var s = 90.0, n = -90.0, w = 180.0, e = -180.0;
    for (final p in _pool) {
      s = math.min(s, p.lat);
      n = math.max(n, p.lat);
      w = math.min(w, p.lng);
      e = math.max(e, p.lng);
    }
    if (n - s < 0.05 && e - w < 0.05) {
      c.animateCamera(CameraUpdate.newLatLngZoom(LatLng((s + n) / 2, (w + e) / 2), 9));
    } else if (e - w > 300) {
      c.animateCamera(CameraUpdate.newLatLngZoom(LatLng(((s + n) / 2).clamp(-60.0, 60.0), 0), 2));
    } else {
      c.animateCamera(CameraUpdate.newLatLngBounds(LatLngBounds(southwest: LatLng(s, w), northeast: LatLng(n, e)), left: 48, top: 110, right: 48, bottom: 70));
    }
  }

  // ───────────────────────── 누르기 ─────────────────────────

  /// 원을 누르면: AI 얼굴이면 AI 카드, 아니면 그 칸의 사람들. 누른 좌표에서 가장 가까운 것을 찾는다.
  Future<void> _tap(math.Point<double> point, LatLng at) async {
    final zoom = _c?.cameraPosition?.zoom ?? 11;
    // AI 먼저(약 30픽셀 안).
    _AiSpot? ai;
    var aiD = double.infinity;
    for (final s in _shown) {
      final d = _px(at.latitude, at.longitude, s.lat, s.lng, zoom);
      if (d < 30 && d < aiD) {
        ai = s;
        aiD = d;
      }
    }
    if (ai != null) return _showAi(ai.bot);

    MapCell? best;
    var bestD = double.infinity;
    for (final c in _cells) {
      final d = _px(at.latitude, at.longitude, c.lat, c.lng, zoom);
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

  // ───────────────────────── 화면 ─────────────────────────

  Widget _chip(IconData icon, String text, VoidCallback onTap, {Color color = AppColors.ink}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 1))]),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color))),
          ]),
        ),
      );

  Widget _status() {
    final aiOn = mapAiOn.value;
    final p = _peopleInView, a = _aiInView;
    return Container(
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
          : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: tr('사람 $p', 'People $p', ja: '人 $p', zh: '真人 $p', tw: '真人 $p'),
                      style: const TextStyle(color: AppColors.teal)),
                  if (aiOn) ...[
                    const TextSpan(text: '  ·  ', style: TextStyle(color: AppColors.inkSoft)),
                    TextSpan(text: 'AI $a', style: const TextStyle(color: AppColors.purple)),
                  ],
                ]),
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                  aiOn
                      ? tr('청록 원 = 그 구역의 사람 수(정확한 위치는 표시하지 않아요) · 보라 점선 = AI', 'Teal circle = people in that zone (exact locations are never shown) · Dashed purple = AI',
                          ja: '青緑の円 = その区画の人数（正確な位置は表示しません）· 紫の点線 = AI', zh: '青色圆圈 = 该区域的人数（不显示精确位置）· 紫色虚线 = AI', tw: '青色圓圈 = 該區域的人數（不顯示精確位置）· 紫色虛線 = AI')
                      : tr('원 = 그 구역의 사람 수 · 정확한 위치는 표시하지 않아요', 'Circle = number of people in that zone · Exact locations are never shown',
                          ja: '円 = その区画の人数 · 正確な位置は表示しません', zh: '圆圈 = 该区域的人数 · 不显示精确位置', tw: '圓圈 = 該區域的人數 · 不顯示精確位置'),
                  style: const TextStyle(fontSize: 11.5, height: 1.3, color: AppColors.inkSoft)),
            ]),
    );
  }

  Widget _aiSwitch() => Container(
        padding: const EdgeInsets.only(left: 11, right: 3, top: 2, bottom: 2),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 1))]),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('AI 포함', 'Include AI', ja: 'AIを含む', zh: '包含 AI', tw: '包含 AI'),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.purple)),
          SizedBox(
            height: 32,
            child: FittedBox(
              child: Switch(
                value: mapAiOn.value,
                activeTrackColor: AppColors.purple,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                onChanged: setMapAiOn,
              ),
            ),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final langName = Language.byCode(appState.targetLang).native;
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
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Align(alignment: AlignmentDirectional.topStart, child: _status())),
            const SizedBox(width: 8),
            _aiSwitch(),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            _chip(Icons.my_location_rounded, tr('내 주변', 'Near me', ja: '自分の周辺', zh: '我附近', tw: '我附近'),
                () => _c?.animateCamera(CameraUpdate.newLatLngZoom(_home, 10.5))),
            if (mapAiOn.value)
              _chip(Icons.public_rounded,
                  tr('$langName 쓰는 곳', 'Where $langName is spoken', ja: '$langNameを使う地域', zh: '说$langName的地方', tw: '說$langName的地方'), _goToAi,
                  color: AppColors.purple),
          ]),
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
