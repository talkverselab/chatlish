import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
import '../state/progress_state.dart';
import 'account_service.dart';
import 'chatlish_api.dart';
import 'photo_verify_service.dart';

/// 사람 매칭(2026-11-27, 2~4단계) — 서버(Worker `/api/people/*`, D1 `cl_*`)와 말하는 곳.
///
/// 설계 = docs/HUMAN_MATCHING_DESIGN.md. 사람끼리의 대화는 서버에 저장된다(AI 대화는 폰에만).
/// 본인확인(휴대전화)은 아직 없어 생년월은 자기 신고다.
class Person {
  final String id, name, zone, native, learning, level, bio, country, city, active, sex;
  final String hello; // 인사에 붙여 온(보낸) 첫 문장 — 받은 인사·보낸 인사 목록에서만
  final int helloAt;
  final int? age;
  final List<String> fluent, interests, photos, learningMore;
  final List<String> talk; // 원하는 대화 방식: text·voice·fix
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
        sex = '${m['sex'] ?? ''}',
        hello = '${m['hello'] ?? ''}',
        helloAt = (m['helloAt'] as num?)?.toInt() ?? 0,
        age = (m['age'] as num?)?.toInt(),
        learningMore = ((m['learningMore'] as List?) ?? const []).map((e) => '$e').toList(),
        talk = ((m['talk'] as List?) ?? const []).map((e) => '$e').toList(),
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
  String get distance => km == null ? '' : (km == 0 ? tr('100km 이상', 'Over 100 km', ja: '100km以上', zh: '100公里以上', tw: '100公里以上') : tr('${km}km 이내', 'Within ${km} km', ja: '${km}km以内', zh: '${km}公里以内', tw: '${km}公里以內', /*L10N*/ x: {'ar': 'ضمن ${km} كم', 'de': 'Im Umkreis von ${km} km', 'el': 'Έως ${km} km', 'es': 'A menos de ${km} km', 'fa': 'تا ${km} کیلومتر', 'fil': 'Sa loob ng ${km} km', 'fr': 'À moins de ${km} km', 'hi': '${km} km के अंदर', 'hu': '${km} km-en belül', 'id': 'Dalam ${km} km', 'it': 'Entro ${km} km', 'kk': '${km} км шегінде', 'km': 'ក្នុងរង្វង់ ${km} គ.ម.', 'lo': 'ພາຍໃນ ${km} ກມ.', 'mn': '${km} км дотор', 'ms': 'Dalam ${km} km', 'my': '${km} km အတွင်း', 'nl': 'Binnen ${km} km', 'pl': 'Do ${km} km', 'pt': 'Até ${km} km', 'ru': 'В пределах ${km} км', 'th': 'ภายใน ${km} กม.', 'tr': '${km} km içinde', 'uz': '${km} km ichida', 'vi': 'Trong vòng ${km} km'} /*END*/));
}

class MyProfile extends Person {
  final int birthYm;
  final bool showMap, hasLoc, recvVerified;
  final String status;
  MyProfile.fromJson(super.m)
      : birthYm = (m['birthYm'] as num?)?.toInt() ?? 0,
        showMap = m['showMap'] != false,
        hasLoc = m['hasLoc'] == true,
        recvVerified = m['recvVerified'] == true,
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
  bool nativeOnly = false, verifiedOnly = false, activeNow = false;
  bool get any => native.isNotEmpty || learning.isNotEmpty || level.isNotEmpty || country.isNotEmpty || proAny;
  bool get proAny => city.isNotEmpty || ageMin > 18 || ageMax < 99 || nativeOnly || activeNow; // 인증된 사람만은 2026-12-27 무료로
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
        'activeNow': activeNow,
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
  int get hellosLeft => (hellosPerDay - hellosToday).clamp(0, hellosPerDay); // 유료도 하루 30명이라 남은 수를 보여 준다

  /// 스토어 화면 찍기 전용(integration_test 가 넣는다): 서버 대신 견본 응답을 돌려준다. 앱에서는 늘 null.
  static Map<String, dynamic>? Function(String path, Map<String, dynamic> body)? demo;

  Future<Map<String, dynamic>> _post(String path, [Map<String, dynamic> body = const {}, int sec = 20]) async {
    final d = demo?.call(path, body);
    if (d != null) return d;
    if (!account.ready) await account.refresh();
    try {
      return await ChatlishApi.post('/people/$path', {
        ...body,
        'tz': DateTime.now().timeZoneOffset.inMinutes,
        'pro': progress.tier.atLeast(Tier.pro),
      }, timeout: Duration(seconds: sec));
    } catch (e) {
      final m = RegExp(r'chatlish \S+ (\d{3}): (.*)$').firstMatch('$e');
      if (m == null) throw PeopleError(0, 'offline', tr('연결하지 못했어요 — 잠시 뒤 다시 해 주세요', 'Couldn’t connect. Please try again in a moment.', ja: '接続できませんでした。しばらくしてからもう一度お試しください', zh: '连接失败，请稍后再试', tw: '連線失敗，請稍後再試'));
      final status = int.parse(m.group(1)!), err = m.group(2)!;
      final limit = switch (err) {
        'no profile' => 'profile',
        'under 14' || 'under 18' => 'age',
        'daily limit' => 'hello',
        'inbox full' => 'full',
        'verify first' => 'verify',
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
        'age' => tr('언어 교환은 만 18세부터 쓸 수 있어요', 'Language exchange is for ages 18 and up', ja: '言語交換は18歳以上の方のみご利用いただけます', zh: '语言交换仅限年满18岁的用户使用', tw: '語言交換僅限年滿18歲的使用者使用'),
        'hello' => tr('오늘 인사할 수 있는 사람을 모두 만났어요', 'You’ve used all of today’s hellos', ja: '今日あいさつできる人数に達しました', zh: '今天可以打招呼的人数已用完', tw: '今天可以打招呼的人數已用完'),
        'pro' => tr('chatlish+ 에서 쓸 수 있어요', 'Available with chatlish+', ja: 'chatlish+ で使えます', zh: 'chatlish+ 可用', tw: 'chatlish+ 可用'),
        'location' => tr('위치를 켜야 볼 수 있어요', 'Turn on location to see this', ja: '位置情報をオンにすると見られます', zh: '开启位置后才能查看', tw: '開啟位置後才能查看'),
        'zone' => tr('이 구역에서는 쓸 수 없는 기능이에요', 'This feature isn’t available for your account', ja: 'このアカウントでは使えない機能です', zh: '你的账号无法使用此功能', tw: '你的帳號無法使用此功能'),
        'suspended' => tr('이용이 잠시 멈춰 있어요', 'Your account is temporarily suspended', ja: 'ご利用が一時停止されています', zh: '你的账号已被暂时停用', tw: '你的帳號已被暫時停用'),
        'banned' => tr('이용이 정지된 계정이에요', 'This account has been banned', ja: '利用停止されたアカウントです', zh: '此账号已被封禁', tw: '此帳號已被停權'),
        'closed' => tr('닫힌 대화방이에요', 'This chat is closed', ja: 'このチャットは終了しています', zh: '此聊天已关闭', tw: '此聊天已關閉'),
        'profile' => tr('프로필을 먼저 만들어 주세요', 'Create your profile first', ja: '先にプロフィールを作成してください', zh: '请先创建个人资料', tw: '請先建立個人檔案'),
        'blocked' => tr('이용 규칙에 맞지 않는 표현이 있어 보내지 않았어요', 'Not sent: it contains language that breaks our guidelines', ja: '利用ルールに合わない表現があるため送信しませんでした', zh: '内容含有违反使用规则的用语，未发送', tw: '內容含有違反使用規則的用語，未傳送'),
        'noface' => tr('얼굴이 잘 보이는 본인 사진만 올릴 수 있어요', 'You can only upload photos of yourself with your face clearly visible', ja: '顔がはっきり写った本人の写真のみアップロードできます', zh: '只能上传脸部清晰的本人照片', tw: '只能上傳臉部清楚的本人照片'),
        'busy' => tr('사진 확인 서버가 바빠요 — 잠시 뒤 다시 해 주세요', 'Photo checking is busy. Please try again in a moment.', ja: '写真の確認が混み合っています。しばらくしてからもう一度お試しください', zh: '照片审核繁忙，请稍后再试', tw: '照片審核忙碌中，請稍後再試'),
        'voicebusy' => tr('지금은 음성 메시지를 보낼 수 없어요 — 잠시 뒤 다시 해 주세요', 'Voice messages can’t be sent right now. Please try again in a moment.', ja: '今はボイスメッセージを送れません。しばらくしてからもう一度お試しください', zh: '现在无法发送语音消息，请稍后再试', tw: '現在無法傳送語音訊息，請稍後再試'),
        'voicemax' => tr('오늘 보낼 수 있는 음성 메시지를 모두 보냈어요', 'You’ve reached today’s voice message limit', ja: '今日送れるボイスメッセージの上限に達しました', zh: '今天的语音消息已达上限', tw: '今天的語音訊息已達上限'),
        _ => err == 'bad photo' ? tr('이 사진은 올릴 수 없어요', 'This photo can’t be uploaded', ja: 'この写真はアップロードできません', zh: '这张照片无法上传', tw: '這張照片無法上傳') : tr('처리하지 못했어요 — 다시 해 주세요', 'Something went wrong. Please try again.', ja: '処理できませんでした。もう一度お試しください', zh: '处理失败，请重试', tw: '處理失敗，請再試一次'),
      };

  void _apply(Map<String, dynamic> r) {
    final p = r['profile'];
    me = p is Map<String, dynamic> ? MyProfile.fromJson(p) : null;
    verifyRequired = r['verifyRequired'] == true;
    pendingPhotos = (r['pendingPhotos'] as num?)?.toInt() ?? 0;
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

  /// 자동 검사가 판단하지 못해 운영자가 보고 있는 내 사진 수(그동안 남에게 안 보인다).
  int pendingPhotos = 0;

  /// 대표 사진을 올리다 난 마지막 오류 — 화면이 한 번 보여 주고 비운다.
  PeopleError? lastPhotoError;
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
    } on PeopleError catch (e) {
      lastPhotoError = e;
      // 받지 않는 사진(얼굴 없음·규칙 위반)은 같은 파일로 다시 올리지 않는다. 그 밖(서버 바쁨 등)은 다음에 다시.
      final path = photoVerify.photoPath;
      if (e.status == 400 && path != null) (await SharedPreferences.getInstance()).setString(_mainKey, path);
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
    List<String> learningMore = const [],
    String sex = '',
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
      'learningMore': learningMore,
      'sex': sex,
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
    lastPhotoError = null;
    await _onPhotoVerify();
    final e = lastPhotoError;
    lastPhotoError = null;
    if (e != null) throw e;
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

  /// 인사하기 — 첫 문장 한 줄을 붙여 보낸다. 상대가 먼저 인사한 사람이면(= 답하기) 방이 바로 열리고 방 번호가 돌아온다.
  Future<String?> hello(Person p, {String text = ''}) async {
    final r = await _post('hello', {'to': p.id, if (text.trim().isNotEmpty) 'text': text.trim()});
    if (!p.greetedMe) hellosToday++; // 받은 인사에 답하는 것은 하루 인사 수에 넣지 않는다(서버와 같은 규칙)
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

  /// 내가 보내고 아직 답을 못 받은 인사.
  Future<List<Person>> sentHellos() async {
    final r = await _post('hellos/sent');
    return ((r['people'] as List?) ?? const []).map((e) => Person.fromJson({...(e as Map<String, dynamic>), 'greeted': true})).toList();
  }

  /// (받은 인사 수, 사람들 — 첫 문장 포함). 2026-12-27 부터 누구에게나 보인다(옛 서버는 무료에게 null).
  Future<(int, List<Person>?)> likesMeList() async {
    final r = await _post('likesme');
    final l = r['people'] as List?;
    likesMe = (r['count'] as num?)?.toInt() ?? 0;
    notifyListeners();
    return (likesMe, l?.map((e) => Person.fromJson({...(e as Map<String, dynamic>), 'greetedMe': true})).toList());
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

  /// 받기 설정 — 사진인증한 사람만 나에게 먼저 인사(누구에게나 무료).
  /// 원하는 대화 방식(text·voice·fix) — 프로필에 보인다.
  Future<void> setTalk(List<String> talk) async {
    await _post('settings', {'talk': talk});
    _apply(await _post('profile/get'));
  }

  Future<void> setRecvVerified(bool on) async {
    await _post('settings', {'recvVerified': on});
    _apply(await _post('profile/get'));
  }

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
      // 2026-12-19: 안드로이드(대략적 위치 권한만)에서 저전력 위치가 실내에서 끝내 안 와 화면이 "처리 중"에 멈췄다
      // → 마지막으로 알려진 위치를 먼저 쓰고, 새로 읽기는 12초에서 끊는다.
      Position? pos;
      try {
        pos = await Geolocator.getLastKnownPosition().timeout(const Duration(seconds: 4));
      } catch (_) {}
      if (pos == null) {
        try {
          pos = await Geolocator.getCurrentPosition(
                  locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 12)))
              .timeout(const Duration(seconds: 14));
        } catch (_) {
          try {
            pos = await Geolocator.getLastKnownPosition().timeout(const Duration(seconds: 4));
          } catch (_) {}
        }
      }
      if (pos == null) return 'error';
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
