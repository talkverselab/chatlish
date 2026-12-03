import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/progress_state.dart';
import 'account_service.dart';
import 'chatlish_api.dart';
import 'photo_verify_service.dart';

/// 사람 매칭(2026-11-27, 2~4단계) — 서버(Worker `/api/people/*`, D1 `cl_*`)와 말하는 곳.
///
/// 설계 = docs/HUMAN_MATCHING_DESIGN.md. 사람끼리의 대화는 서버에 저장된다(AI 대화는 폰에만).
/// 본인확인(휴대전화)은 아직 없어 생년월은 자기 신고다.
class Person {
  final String id, name, zone, native, learning, level, bio, country, city, active;
  final int? age;
  final List<String> fluent, interests, photos;
  final int avatar;
  final bool verified, boosted, greeted, greetedMe;
  final int? km; // 거리 구간(1·3·5·10·30·100, 0 = 그 이상). 가까운 사람에서만.
  final int match; // 언어가 서로 맞는 정도 0~2

  Person.fromJson(Map<String, dynamic> m)
      : id = '${m['id']}',
        name = '${m['name'] ?? ''}',
        zone = '${m['zone'] ?? 'adult'}',
        native = '${m['native'] ?? ''}',
        learning = '${m['learning'] ?? ''}',
        level = '${m['level'] ?? ''}',
        bio = '${m['bio'] ?? ''}',
        country = '${m['country'] ?? ''}',
        city = '${m['city'] ?? ''}',
        active = '${m['active'] ?? ''}',
        age = (m['age'] as num?)?.toInt(),
        fluent = ((m['fluent'] as List?) ?? const []).map((e) => '$e').toList(),
        interests = ((m['interests'] as List?) ?? const []).map((e) => '$e').toList(),
        photos = ((m['photos'] as List?) ?? const []).map((e) => '$e').toList(),
        avatar = (m['avatar'] as num?)?.toInt() ?? 0,
        verified = m['verified'] == true,
        boosted = m['boosted'] == true,
        greeted = m['greeted'] == true,
        greetedMe = m['greetedMe'] == true,
        km = (m['km'] as num?)?.toInt(),
        match = (m['match'] as num?)?.toInt() ?? 0;

  bool get minor => zone == 'minor';
  String get place => [if (city.isNotEmpty) city, if (country.isNotEmpty) country].join(', ');
  String get distance => km == null ? '' : (km == 0 ? '100km 이상' : '${km}km 이내');
}

class MyProfile extends Person {
  final int birthYm;
  final bool showMap, hasLoc;
  final String status;
  MyProfile.fromJson(super.m)
      : birthYm = (m['birthYm'] as num?)?.toInt() ?? 0,
        showMap = m['showMap'] != false,
        hasLoc = m['hasLoc'] == true,
        status = '${m['status'] ?? 'active'}',
        super.fromJson();
}

class PeopleMatch {
  final String id, lastText;
  final int lastAt, unread;
  final bool lastMine;
  final Person person;
  PeopleMatch.fromJson(Map<String, dynamic> m)
      : id = '${m['id']}',
        lastText = '${m['lastText'] ?? ''}',
        lastAt = (m['lastAt'] as num?)?.toInt() ?? 0,
        unread = (m['unread'] as num?)?.toInt() ?? 0,
        lastMine = m['lastMine'] == true,
        person = Person.fromJson(m['person'] as Map<String, dynamic>);
}

class PeopleMsg {
  final int id, at;
  final bool mine;
  final String text, kind;
  final int sec; // 음성 메시지 길이(초). 글 메시지는 0
  String? translation;
  PeopleMsg({required this.id, required this.at, required this.mine, required this.text, this.kind = 'text', this.sec = 0});
  /// 음성 파일이 있는 메시지. audiohold = 받아쓰지 못해 운영자 확인을 기다리는 내 음성(상대에게는 아직 안 감).
  bool get isAudio => kind == 'audio' || kind == 'audiohold';
  bool get held => kind == 'audiohold';
  PeopleMsg.fromJson(Map<String, dynamic> m)
      : id = (m['id'] as num).toInt(),
        at = (m['at'] as num?)?.toInt() ?? 0,
        mine = m['mine'] == true,
        text = '${m['text'] ?? ''}',
        kind = '${m['kind'] ?? 'text'}',
        sec = (m['sec'] as num?)?.toInt() ?? 0;
}

class MapCell {
  final String cell;
  final int n;
  final double lat, lng;
  MapCell.fromJson(Map<String, dynamic> m)
      : cell = '${m['cell']}',
        n = (m['n'] as num).toInt(),
        lat = (m['lat'] as num).toDouble(),
        lng = (m['lng'] as num).toDouble();
}

class DeckFilters {
  String native = '', learning = '', level = '', country = '', city = '';
  int ageMin = 18, ageMax = 99;
  bool nativeOnly = false, verifiedOnly = false;
  bool get any => native.isNotEmpty || learning.isNotEmpty || level.isNotEmpty || country.isNotEmpty || proAny;
  bool get proAny => city.isNotEmpty || ageMin > 18 || ageMax < 99 || nativeOnly || verifiedOnly;
  Map<String, dynamic> toJson() => {
        if (native.isNotEmpty) 'native': native,
        if (learning.isNotEmpty) 'learning': learning,
        if (level.isNotEmpty) 'level': level,
        if (country.isNotEmpty) 'country': country,
        if (city.isNotEmpty) 'city': city,
        'ageMin': ageMin,
        'ageMax': ageMax,
        'nativeOnly': nativeOnly,
        'verifiedOnly': verifiedOnly,
      };
}

/// 서버가 거절한 이유(`limit`)를 화면이 가를 수 있게.
class PeopleError implements Exception {
  final int status;
  final String limit, message;
  PeopleError(this.status, this.limit, this.message);
  @override
  String toString() => message;
}

class PeopleService extends ChangeNotifier {
  MyProfile? me;
  bool loaded = false, offline = false;
  bool verifyRequired = false;
  int hellosToday = 0, hellosPerDay = 3, nearbyKm = 10, proNearbyKm = 100, maxPhotos = 4;
  int boostUntil = 0, boostNextAt = 0;
  List<PeopleMatch> matches = [];
  int likesMe = 0;
  final filters = DeckFilters();
  Timer? _timer;

  bool get hasProfile => me != null;
  bool get isPro => progress.tier.atLeast(Tier.pro) && !(me?.minor ?? false);
  int get unread => matches.fold(0, (a, m) => a + m.unread);
  int get hellosLeft => isPro ? -1 : (hellosPerDay - hellosToday).clamp(0, hellosPerDay);

  Future<Map<String, dynamic>> _post(String path, [Map<String, dynamic> body = const {}, int sec = 20]) async {
    if (!account.ready) await account.refresh();
    try {
      return await ChatlishApi.post('/people/$path', {
        ...body,
        'tz': DateTime.now().timeZoneOffset.inMinutes,
        'pro': progress.tier.atLeast(Tier.pro),
      }, timeout: Duration(seconds: sec));
    } catch (e) {
      final m = RegExp(r'chatlish \S+ (\d{3}): (.*)$').firstMatch('$e');
      if (m == null) throw PeopleError(0, 'offline', '연결하지 못했어요 — 잠시 뒤 다시 해 주세요');
      final status = int.parse(m.group(1)!), err = m.group(2)!;
      final limit = switch (err) {
        'no profile' => 'profile',
        'under 14' => 'age',
        'daily limit' => 'hello',
        'pro only' => 'pro',
        'location off' => 'location',
        'not available' || 'avatars only' => 'zone',
        'suspended' => 'suspended',
        'banned' => 'banned',
        'room closed' => 'closed',
        'blocked text' => 'blocked',
        'voice unavailable' => 'voicebusy',
        'too many voice messages' => 'voicemax',
        _ => '',
      };
      throw PeopleError(status, limit, _say(limit, err));
    }
  }

  String _say(String limit, String err) => switch (limit) {
        'age' => '만 14세부터 쓸 수 있어요',
        'hello' => '오늘 인사할 수 있는 사람을 모두 만났어요',
        'pro' => 'Pro 에서 쓸 수 있어요',
        'location' => '위치를 켜야 볼 수 있어요',
        'zone' => '이 구역에서는 쓸 수 없는 기능이에요',
        'suspended' => '이용이 잠시 멈춰 있어요',
        'banned' => '이용이 정지된 계정이에요',
        'closed' => '닫힌 대화방이에요',
        'profile' => '프로필을 먼저 만들어 주세요',
        'blocked' => '이용 규칙에 맞지 않는 표현이 있어 보내지 않았어요',
        'noface' => '얼굴이 잘 보이는 본인 사진만 올릴 수 있어요',
        'busy' => '사진 확인 서버가 바빠요 — 잠시 뒤 다시 해 주세요',
        'voicebusy' => '지금은 음성 메시지를 보낼 수 없어요 — 잠시 뒤 다시 해 주세요',
        'voicemax' => '오늘 보낼 수 있는 음성 메시지를 모두 보냈어요',
        _ => err == 'bad photo' ? '이 사진은 올릴 수 없어요' : '처리하지 못했어요 — 다시 해 주세요',
      };

  void _apply(Map<String, dynamic> r) {
    final p = r['profile'];
    me = p is Map<String, dynamic> ? MyProfile.fromJson(p) : null;
    verifyRequired = r['verifyRequired'] == true;
    final l = (r['limits'] as Map?) ?? const {};
    hellosToday = (l['hellosToday'] as num?)?.toInt() ?? 0;
    hellosPerDay = (l['hellosPerDay'] as num?)?.toInt() ?? 3;
    nearbyKm = (l['nearbyKm'] as num?)?.toInt() ?? 10;
    proNearbyKm = (l['proNearbyKm'] as num?)?.toInt() ?? 100;
    maxPhotos = (l['maxPhotos'] as num?)?.toInt() ?? 4;
    final b = (r['boost'] as Map?) ?? const {};
    boostUntil = (b['until'] as num?)?.toInt() ?? 0;
    boostNextAt = (b['nextAt'] as num?)?.toInt() ?? 0;
    loaded = true;
    offline = false;
    notifyListeners();
  }

  /// 앱을 켤 때 한 번. 프로필이 있으면 방 목록을 주기적으로 묻는다(안 읽은 메시지 표시).
  Future<void> init() async {
    try {
      _apply(await _post('profile/get'));
    } on PeopleError {
      offline = true;
      loaded = true;
      notifyListeners();
    }
    photoVerify.removeListener(_onPhotoVerify);
    photoVerify.addListener(_onPhotoVerify);
    if (hasProfile) {
      _onPhotoVerify();
      refreshMatches();
      if (me!.zone == 'adult' && me!.hasLoc) updateLocation(ask: false); // 켜 둔 사람만, 앱을 열 때 한 번
    }
    _timer ??= Timer.periodic(const Duration(seconds: 25), (_) {
      if (hasProfile) refreshMatches();
    });
  }

  // 대표 사진 = 사진인증이 본 그 파일. 폰에서 사진이 바뀌면 서버 프로필에도 올리고, 인증 결과가 바뀌면 배지를 맞춘다.
  static const _mainKey = 'people_main_photo_v1';
  String? _lastState;
  bool _syncing = false;
  Future<void> _onPhotoVerify() async {
    if (me == null || me!.minor || _syncing || photoVerify.busy) return;
    _syncing = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = photoVerify.photoPath;
      if (path != null && prefs.getString(_mainKey) != path) {
        await putPhoto(0, path);
        await prefs.setString(_mainKey, path);
      } else if (photoVerify.state != _lastState) {
        await syncVerified();
      }
      _lastState = photoVerify.state;
    } on PeopleError {
      // 다음에 다시.
    } finally {
      _syncing = false;
    }
  }

  Future<void> saveProfile({
    required String name,
    int? birthYm,
    required String native,
    required String learning,
    required String level,
    required String bio,
    required List<String> interests,
    required List<String> fluent,
    required String country,
    required String city,
    required int avatar,
    required bool showMap,
    bool agreed = false,
  }) async {
    final created = me == null;
    _apply(await _post('profile/set', {
      'name': name,
      if (birthYm != null) 'birthYm': birthYm,
      'native': native,
      'learning': learning,
      'level': level,
      'bio': bio,
      'interests': interests,
      'fluent': fluent,
      'country': country,
      'city': city,
      'avatar': avatar,
      'showMap': showMap,
      'agreed': agreed,
    }));
    if (created) _onPhotoVerify();
  }

  Future<void> deleteProfile() async {
    await _post('profile/delete');
    me = null;
    matches = [];
    likesMe = 0;
    notifyListeners();
  }

  /// 사진 올리기. 첫 번째 칸(대표 사진)은 사진인증이 본 그 파일을 그대로 올려야 인증이 이어진다.
  Future<void> putPhoto(int ord, String path) async {
    final data = base64Encode(await File(path).readAsBytes());
    _apply(await _post('photo/put', {'ord': ord, 'data': data}, 45));
  }

  Future<void> delPhoto(String id) async => _apply(await _post('photo/del', {'id': id}));

  /// 사진인증 결과를 프로필에 다시 맞춘다(대표 사진이 인증받은 사진과 같은지 서버가 본다).
  Future<void> syncVerified() async {
    try {
      _apply(await _post('verify/sync'));
    } on PeopleError {
      // 다음에.
    }
  }

  /// 대표 사진을 바꿀 때: 폰의 사진인증 사진을 바꾸면(인증이 풀린다) 위의 듣는 쪽이 서버에 올린다.
  Future<void> setMainPhoto(String pickedPath) async {
    await photoVerify.setPhoto(pickedPath);
    await _onPhotoVerify();
  }

  Map<String, String> get photoHeaders => {
        if (ChatlishApi.accountId != null) 'X-Account': ChatlishApi.accountId!,
        if (ChatlishApi.accountToken != null) 'X-Token': ChatlishApi.accountToken!,
      };
  String photoUrl(String id) => '${ChatlishApi.endpoint}/people/photo/$id';

  // ---- 덱 · 인사 -----------------------------------------------------------
  Future<List<Person>> deck() async {
    final r = await _post('deck', {'filters': filters.toJson()});
    return ((r['cards'] as List?) ?? const []).map((e) => Person.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// 인사하기. 서로 인사했으면 방 번호가 돌아온다.
  Future<String?> hello(Person p) async {
    final r = await _post('hello', {'to': p.id});
    hellosToday++;
    notifyListeners();
    if (r['matched'] == true) {
      await refreshMatches();
      return '${r['matchId']}';
    }
    return null;
  }

  Future<void> pass(Person p) async {
    try {
      await _post('pass', {'to': p.id});
    } on PeopleError {
      // 넘기기는 실패해도 화면을 막지 않는다.
    }
  }

  Future<Person?> undo() async {
    final r = await _post('undo');
    final p = r['person'];
    return p is Map<String, dynamic> ? Person.fromJson(p) : null;
  }

  /// (받은 인사 수, Pro 면 사람들).
  Future<(int, List<Person>?)> likesMeList() async {
    final r = await _post('likesme');
    final l = r['people'] as List?;
    likesMe = (r['count'] as num?)?.toInt() ?? 0;
    notifyListeners();
    return (likesMe, l?.map((e) => Person.fromJson(e as Map<String, dynamic>)).toList());
  }

  Future<void> boost() async {
    final r = await _post('boost');
    boostUntil = (r['until'] as num?)?.toInt() ?? 0;
    boostNextAt = DateTime.now().millisecondsSinceEpoch + 7 * 86400000;
    notifyListeners();
  }

  // ---- 방 -----------------------------------------------------------------
  Future<void> refreshMatches() async {
    try {
      final r = await _post('matches');
      matches = ((r['matches'] as List?) ?? const []).map((e) => PeopleMatch.fromJson(e as Map<String, dynamic>)).toList();
      likesMe = (r['likesMe'] as num?)?.toInt() ?? 0;
      notifyListeners();
    } on PeopleError {
      // 다음 주기에.
    }
  }

  PeopleMatch? matchById(String id) {
    for (final m in matches) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// (새 메시지, 방이 열려 있는지, 상대가 읽은 마지막 번호)
  Future<(List<PeopleMsg>, bool, int)> messages(String matchId, int after) async {
    final r = await _post('msgs', {'match': matchId, 'after': after});
    return (
      ((r['msgs'] as List?) ?? const []).map((e) => PeopleMsg.fromJson(e as Map<String, dynamic>)).toList(),
      r['open'] != false,
      (r['peerRead'] as num?)?.toInt() ?? 0,
    );
  }

  Future<PeopleMsg> send(String matchId, String text, {bool voice = false}) async {
    final r = await _post('send', {'match': matchId, 'text': text, if (voice) 'kind': 'voice'});
    return PeopleMsg(
        id: (r['id'] as num).toInt(), at: (r['at'] as num).toInt(), mine: true, text: '${r['text']}', kind: voice ? 'voice' : 'text');
  }

  /// 음성 메시지 보내기. 서버가 받아쓴 글로 먼저 거른 뒤 올린다(금지 표현 = 거절, 받아쓰지 못함 = 운영자 확인 대기).
  Future<PeopleMsg> sendVoice(String matchId, String path, int sec) async {
    final bytes = await File(path).readAsBytes();
    final r = await _post('voice/send', {'match': matchId, 'audio': base64Encode(bytes), 'sec': sec}, 60);
    final m = PeopleMsg(
        id: (r['id'] as num).toInt(), at: (r['at'] as num).toInt(), mine: true, text: '${r['text'] ?? ''}', kind: '${r['kind'] ?? 'audio'}', sec: sec);
    try {
      await File(path).rename(await _voicePath(m.id));
    } catch (_) {}
    return m;
  }

  Future<String> _voicePath(int id) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/pvoice');
    await dir.create(recursive: true);
    return '${dir.path}/$id.m4a';
  }

  /// 음성 파일(폰에 없으면 서버에서 받아 임시 폴더에 둔다). 못 받으면 null.
  Future<String?> voiceFile(int id) async {
    final path = await _voicePath(id);
    if (File(path).existsSync()) return path;
    try {
      final r = await _post('voice/get', {'id': id}, 30);
      final a = r['audio'];
      if (a is! String || a.isEmpty) return null;
      await File(path).writeAsBytes(base64Decode(a));
      return path;
    } on PeopleError {
      return null;
    }
  }

  Future<void> leave(String matchId) async {
    await _post('leave', {'match': matchId});
    matches.removeWhere((m) => m.id == matchId);
    notifyListeners();
  }

  // ---- 안전 ---------------------------------------------------------------
  Future<void> block(String id) async {
    await _post('block', {'target': id});
    matches.removeWhere((m) => m.person.id == id);
    notifyListeners();
  }

  Future<void> unblock(String id) async => _post('unblock', {'target': id});

  Future<List<Map<String, dynamic>>> blocks() async =>
      (((await _post('blocks'))['blocks'] as List?) ?? const []).cast<Map<String, dynamic>>();

  Future<void> report(String id, String reason, {String? matchId, String detail = '', List<int> msgIds = const []}) async {
    await _post('report', {'target': id, 'reason': reason, 'detail': detail, 'msgIds': msgIds, if (matchId != null) 'match': matchId});
    matches.removeWhere((m) => m.person.id == id);
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> myReports() async =>
      (((await _post('reports'))['reports'] as List?) ?? const []).cast<Map<String, dynamic>>();

  // ---- 위치(성인 구역) — 좌표는 폰 밖으로 나가지 않고 약 1km 칸 번호만 보낸다 -------
  ({double lat, double lng})? lastFix;

  /// 지금 위치를 한 번 읽어 칸 번호를 서버에 올린다. 결과: ok | denied | off | zone | error.
  Future<String> updateLocation({bool ask = true}) async {
    if (me == null || me!.minor) return 'zone';
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return 'off';
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return 'denied';
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 20)));
      lastFix = (lat: pos.latitude, lng: pos.longitude);
      await _post('loc', {'cell': geohash(pos.latitude, pos.longitude, 6)});
      _apply(await _post('profile/get'));
      return 'ok';
    } on PeopleError catch (e) {
      return e.limit == 'zone' ? 'zone' : 'error';
    } catch (_) {
      return 'error';
    }
  }

  Future<void> clearLocation() async {
    await _post('loc', {'clear': true});
    _apply(await _post('profile/get'));
  }

  Future<List<Person>> nearby(int km) async {
    final r = await _post('nearby', {'km': km});
    return ((r['people'] as List?) ?? const []).map((e) => Person.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<MapCell>> mapCells(double lat, double lng, double zoom) async {
    final r = await _post('map', {'lat': lat, 'lng': lng, 'zoom': zoom});
    return ((r['cells'] as List?) ?? const []).map((e) => MapCell.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Person>> cellPeople(String cell, double lat, double lng) async {
    final r = await _post('cell', {'cell': cell, 'lat': lat, 'lng': lng});
    return ((r['people'] as List?) ?? const []).map((e) => Person.fromJson(e as Map<String, dynamic>)).toList();
  }

  static const _b32 = '0123456789bcdefghjkmnpqrstuvwxyz';
  static String geohash(double lat, double lng, int n) {
    var la0 = -90.0, la1 = 90.0, lo0 = -180.0, lo1 = 180.0;
    var even = true, v = 0, bits = 0;
    final out = StringBuffer();
    while (out.length < n) {
      if (even) {
        final mid = (lo0 + lo1) / 2;
        if (lng >= mid) {
          v = v * 2 + 1;
          lo0 = mid;
        } else {
          v *= 2;
          lo1 = mid;
        }
      } else {
        final mid = (la0 + la1) / 2;
        if (lat >= mid) {
          v = v * 2 + 1;
          la0 = mid;
        } else {
          v *= 2;
          la1 = mid;
        }
      }
      even = !even;
      if (++bits == 5) {
        out.write(_b32[v]);
        v = 0;
        bits = 0;
      }
    }
    return out.toString();
  }
}

final people = PeopleService();
