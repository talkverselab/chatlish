import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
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
    if (photoPath == null) return ('error', tr('프로필 사진을 먼저 골라 주세요', 'Choose a profile photo first', ja: '先にプロフィール写真を選んでください', zh: '请先选择头像照片', tw: '請先選擇大頭貼照片'));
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
      // 통과하면 창립 멤버 혜택이 서버에서 열린다 — 앱을 다시 켜지 않아도 바로 등급을 읽는다.
      if (result == 'pass') unawaited(account.refresh());
      return (result, _message(result, '${r['reason']}'));
    } catch (e) {
      final code = RegExp(r'chatlish \S+ (\d{3})').firstMatch('$e')?.group(1);
      return ('error', code == '429' ? tr('오늘은 더 시도할 수 없어요 — 내일 다시 해 주세요', 'No more tries today. Please try again tomorrow.', ja: '今日はこれ以上試せません。明日もう一度お試しください', zh: '今天不能再试了，请明天再试', tw: '今天不能再試了，請明天再試') : tr('확인하지 못했어요 — 연결을 확인하고 다시 해 주세요', 'Couldn’t check your photos. Check your connection and try again.', ja: '確認できませんでした。接続を確認してもう一度お試しください', zh: '无法确认，请检查网络后重试', tw: '無法確認，請檢查網路後再試一次'));
    } finally {
      busy = false;
      // 셀카는 판정 뒤 폰에서도 지운다.
      File(frontPath).delete().ignore();
      File(posePath).delete().ignore();
      notifyListeners();
    }
  }

  String _message(String result, String reason) {
    if (result == 'pass') return tr('인증됐어요', 'You’re verified', ja: '認証されました', zh: '已通过认证', tw: '已通過認證');
    if (result == 'review') return tr('자동으로 확신하지 못했어요 — 검토 뒤 알려 드릴게요', 'We couldn’t confirm automatically. We’ll review it and let you know.', ja: '自動では確認できませんでした。確認後にお知らせします', zh: '无法自动确认，审核后会通知你', tw: '無法自動確認，審核後會通知你');
    return switch (reason) {
      'no_face_profile' => tr('프로필 사진에서 얼굴을 찾지 못했어요 — 얼굴이 잘 보이는 사진으로 바꿔 주세요', 'We couldn’t find a face in your profile photo. Use one where your face is clear.', ja: 'プロフィール写真から顔を見つけられませんでした。顔がはっきり写った写真に変えてください', zh: '头像照片里没找到脸，请换一张脸部清晰的照片', tw: '大頭貼照片裡找不到臉，請換一張臉部清楚的照片'),
      'no_face_front' || 'face_too_small' => tr('정면 셀카에서 얼굴이 잘 안 보여요 — 밝은 곳에서 가까이 찍어 주세요', 'Your face is hard to see in the front selfie. Move closer and find better light.', ja: '正面の自撮りで顔がよく見えません。明るい場所で近づいて撮ってください', zh: '正面自拍看不清脸，请在明亮的地方靠近拍', tw: '正面自拍看不清楚臉，請在明亮的地方靠近拍'),
      'no_face_pose' => tr('두 번째 셀카에서 얼굴을 찾지 못했어요 — 너무 많이 돌리지 말고 다시 찍어 주세요', 'We couldn’t find a face in the second selfie. Turn a little less and retake it.', ja: '2枚目の自撮りから顔を見つけられませんでした。回しすぎずに撮り直してください', zh: '第二张自拍里没找到脸，头别转太多，再拍一次', tw: '第二張自拍裡找不到臉，頭別轉太多，再拍一次'),
      'two_faces_front' || 'two_faces_pose' => tr('셀카에는 혼자만 나오게 찍어 주세요', 'Make sure you’re the only one in the selfie', ja: '自撮りには自分だけが写るようにしてください', zh: '自拍里请只拍你一个人', tw: '自拍裡請只拍你一個人'),
      'front_not_straight' => tr('첫 번째 셀카는 정면을 보고 찍어 주세요', 'Look straight at the camera for the first selfie', ja: '1枚目の自撮りは正面を向いて撮ってください', zh: '第一张自拍请正对镜头', tw: '第一張自拍請正對鏡頭'),
      'pose_not_done' => tr('두 번째 셀카는 고개를 옆으로 더 돌려서 찍어 주세요', 'Turn your head further to the side for the second selfie', ja: '2枚目の自撮りは顔をもっと横に向けて撮ってください', zh: '第二张自拍请把头再往侧面转一些', tw: '第二張自拍請把頭再往側面轉一些'),
      'pose_other_person' => tr('두 셀카가 같은 사람으로 보이지 않아요 — 다시 찍어 주세요', 'The two selfies don’t look like the same person. Please retake them.', ja: '2枚の自撮りが同じ人に見えません。撮り直してください', zh: '两张自拍看起来不像同一个人，请重拍', tw: '兩張自拍看起來不像同一個人，請重拍'),
      'not_same_person' => tr('프로필 사진과 셀카가 같은 사람으로 보이지 않아요', 'Your profile photo and selfie don’t look like the same person', ja: 'プロフィール写真と自撮りが同じ人に見えません', zh: '头像照片和自拍看起来不像同一个人', tw: '大頭貼照片和自拍看起來不像同一個人'),
      _ => tr('인증하지 못했어요 — 다시 해 주세요', 'Couldn’t verify you. Please try again.', ja: '認証できませんでした。もう一度お試しください', zh: '认证失败，请重试', tw: '認證失敗，請再試一次'),
    };
  }
}

final photoVerify = PhotoVerifyService();
