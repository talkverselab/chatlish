import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_service.dart';
import 'chatlish_api.dart';

/// 사진인증(2026-11-26, 자동 판정) — 프로필 사진이 본인인지 셀카 두 장으로 확인한다.
///
/// 프로필 사진 + 정면 셀카 + 고개를 옆으로 돌린 셀카 → Worker `/api/verify/photo` → GB10 얼굴 대조.
/// 사진은 서버에 저장되지 않고 결과만 남는다. 프로필 사진은 이 폰(`Documents/profile/`)에만 둔다(서버 프로필은 2단계).
class PhotoVerifyService extends ChangeNotifier {
  static const _photoKey = 'profile_photo_path_v1';
  static const _stateKey = 'photo_verify_state_v1'; // pass | review
  SharedPreferences? _prefs;

  String? photoPath;
  String? state;
  bool busy = false;

  bool get verified => state == 'pass';
  bool get inReview => state == 'review';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs?.getString(_photoKey);
    photoPath = (p != null && File(p).existsSync()) ? p : null;
    state = photoPath == null ? null : _prefs?.getString(_stateKey);
  }

  /// 프로필 사진을 바꾸면 인증이 풀린다.
  Future<void> setPhoto(String pickedPath) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/profile');
    await dir.create(recursive: true);
    final dst = '${dir.path}/photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(pickedPath).copy(dst);
    final old = photoPath;
    photoPath = dst;
    state = null;
    await _prefs?.setString(_photoKey, dst);
    await _prefs?.remove(_stateKey);
    if (old != null) File(old).delete().ignore();
    notifyListeners();
  }

  /// 결과 = (result, 사용자에게 보일 문구). result: pass | review | fail | error.
  Future<(String, String)> verify(String frontPath, String posePath) async {
    if (photoPath == null) return ('error', '프로필 사진을 먼저 골라 주세요');
    busy = true;
    notifyListeners();
    try {
      if (!account.ready) await account.refresh();
      String b64(String p) => base64Encode(File(p).readAsBytesSync());
      final r = await ChatlishApi.post('/verify/photo', {
        'profile': b64(photoPath!),
        'front': b64(frontPath),
        'pose': b64(posePath),
        'tz': DateTime.now().timeZoneOffset.inMinutes,
      }, timeout: const Duration(seconds: 45));
      final result = '${r['result']}';
      if (result == 'pass' || result == 'review') {
        state = result;
        await _prefs?.setString(_stateKey, result);
      }
      return (result, _message(result, '${r['reason']}'));
    } catch (e) {
      final code = RegExp(r'chatlish \S+ (\d{3})').firstMatch('$e')?.group(1);
      return ('error', code == '429' ? '오늘은 더 시도할 수 없어요 — 내일 다시 해 주세요' : '확인하지 못했어요 — 연결을 확인하고 다시 해 주세요');
    } finally {
      busy = false;
      // 셀카는 판정 뒤 폰에서도 지운다.
      File(frontPath).delete().ignore();
      File(posePath).delete().ignore();
      notifyListeners();
    }
  }

  String _message(String result, String reason) {
    if (result == 'pass') return '인증됐어요';
    if (result == 'review') return '자동으로 확신하지 못했어요 — 검토 뒤 알려 드릴게요';
    return switch (reason) {
      'no_face_profile' => '프로필 사진에서 얼굴을 찾지 못했어요 — 얼굴이 잘 보이는 사진으로 바꿔 주세요',
      'no_face_front' || 'face_too_small' => '정면 셀카에서 얼굴이 잘 안 보여요 — 밝은 곳에서 가까이 찍어 주세요',
      'no_face_pose' => '두 번째 셀카에서 얼굴을 찾지 못했어요 — 너무 많이 돌리지 말고 다시 찍어 주세요',
      'two_faces_front' || 'two_faces_pose' => '셀카에는 혼자만 나오게 찍어 주세요',
      'front_not_straight' => '첫 번째 셀카는 정면을 보고 찍어 주세요',
      'pose_not_done' => '두 번째 셀카는 고개를 옆으로 더 돌려서 찍어 주세요',
      'pose_other_person' => '두 셀카가 같은 사람으로 보이지 않아요 — 다시 찍어 주세요',
      'not_same_person' => '프로필 사진과 셀카가 같은 사람으로 보이지 않아요',
      _ => '인증하지 못했어요 — 다시 해 주세요',
    };
  }
}

final photoVerify = PhotoVerifyService();
