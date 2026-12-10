import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/tr.dart';
import '../../services/photo_verify_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/ui_kit.dart';

/// 사진인증 화면 — ① 프로필 사진 ② 정면 셀카 ③ 고개를 옆으로 돌린 셀카 → 자동 판정.
/// 셀카는 카메라로만 찍는다(갤러리에서 고를 수 없다).
class PhotoVerifyScreen extends StatefulWidget {
  const PhotoVerifyScreen({super.key});

  @override
  State<PhotoVerifyScreen> createState() => _PhotoVerifyScreenState();
}

class _PhotoVerifyScreenState extends State<PhotoVerifyScreen> {
  final _picker = ImagePicker();
  String? _front;
  String? _pose;
  String? _message;
  bool _failed = false;

  Future<String?> _pick(ImageSource src) async {
    try {
      final x = await _picker.pickImage(
          source: src, preferredCameraDevice: CameraDevice.front, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      return x?.path;
    } catch (_) {
      if (mounted) setState(() => _message = src == ImageSource.camera ? tr('카메라를 열지 못했어요', 'Couldn’t open the camera', ja: 'カメラを開けませんでした', zh: '无法打开相机', tw: '無法開啟相機') : tr('사진을 불러오지 못했어요', 'Couldn’t load the photo', ja: '写真を読み込めませんでした', zh: '无法加载照片', tw: '無法載入照片'));
      return null;
    }
  }

  Future<void> _choosePhoto() async {
    final p = await _pick(ImageSource.gallery);
    if (p == null) return;
    await photoVerify.setPhoto(p);
    setState(() {
      _front = null;
      _pose = null;
      _message = null;
    });
  }

  Future<void> _shoot(bool pose) async {
    final p = await _pick(ImageSource.camera);
    if (p == null) return;
    setState(() {
      if (pose) {
        _pose = p;
      } else {
        _front = p;
      }
      _message = null;
    });
  }

  Future<void> _submit() async {
    final (result, msg) = await photoVerify.verify(_front!, _pose!);
    if (!mounted) return;
    setState(() {
      _front = null;
      _pose = null;
      _failed = result != 'pass' && result != 'review';
      _message = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: photoVerify,
      builder: (context, _) {
        final hasPhoto = photoVerify.photoPath != null;
        final done = photoVerify.verified || photoVerify.inReview;
        return Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(title: Text(tr('사진인증', 'Photo verification', ja: '写真認証', zh: '照片认证', tw: '照片認證')), backgroundColor: AppColors.bg, elevation: 0),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
            children: [
              Text(tr('프로필 사진이 본인인지 확인해요', 'Confirm your profile photo is really you', ja: 'プロフィール写真が本人か確認します', zh: '确认头像照片是你本人', tw: '確認大頭貼照片是你本人'), style: AppType.serif(20)),
              const SizedBox(height: 6),
              Text(tr('셀카 두 장은 확인에만 쓰고 저장하지 않아요. 프로필 사진을 바꾸면 다시 인증해야 해요.', 'Your two selfies are used only for this check and are never stored. If you change your profile photo, you’ll need to verify again.', ja: '自撮り2枚は確認にのみ使い、保存しません。プロフィール写真を変えると、もう一度認証が必要です。', zh: '两张自拍只用于确认，不会保存。更换头像照片后需要重新认证。', tw: '兩張自拍只用於確認，不會儲存。更換大頭貼照片後需要重新認證。'),
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 20),
              _step(
                n: 1,
                title: tr('프로필 사진', 'Profile photo', ja: 'プロフィール写真', zh: '头像照片', tw: '大頭貼照片'),
                sub: hasPhoto ? tr('얼굴이 잘 보이는 사진인지 확인해 주세요', 'Make sure your face is clearly visible', ja: '顔がはっきり写っているか確認してください', zh: '请确认照片里脸部清晰', tw: '請確認照片裡臉部清楚') : tr('얼굴이 잘 보이는 사진을 골라 주세요', 'Choose a photo where your face is clearly visible', ja: '顔がはっきり写った写真を選んでください', zh: '请选择一张脸部清晰的照片', tw: '請選擇一張臉部清楚的照片'),
                path: photoVerify.photoPath,
                action: hasPhoto ? tr('바꾸기', 'Change', ja: '変更', zh: '更换', tw: '更換') : tr('고르기', 'Choose', ja: '選ぶ', zh: '选择', tw: '選擇'),
                onTap: photoVerify.busy ? null : _choosePhoto,
                badge: photoVerify.verified ? tr('인증됨', 'Verified', ja: '認証済み', zh: '已认证', tw: '已認證') : photoVerify.inReview ? tr('검토 중', 'In review', ja: '確認中', zh: '审核中', tw: '審核中') : null,
              ),
              if (hasPhoto && !done) ...[
                _step(
                  n: 2,
                  title: tr('정면 셀카', 'Front selfie', ja: '正面の自撮り', zh: '正面自拍', tw: '正面自拍'),
                  sub: tr('밝은 곳에서 정면을 보고, 혼자만 나오게', 'Face the camera in good light, with only you in the shot', ja: '明るい場所で正面を向き、自分だけが写るように', zh: '在明亮的地方正对镜头，只拍你一个人', tw: '在明亮的地方正對鏡頭，只拍你一個人'),
                  path: _front,
                  action: _front == null ? tr('찍기', 'Take', ja: '撮る', zh: '拍摄', tw: '拍攝') : tr('다시 찍기', 'Retake', ja: '撮り直す', zh: '重拍', tw: '重拍'),
                  onTap: photoVerify.busy ? null : () => _shoot(false),
                ),
                _step(
                  n: 3,
                  title: tr('고개를 옆으로 돌린 셀카', 'Selfie with your head turned', ja: '顔を横に向けた自撮り', zh: '侧头自拍', tw: '側頭自拍'),
                  sub: tr('폰은 그대로 두고 고개만 왼쪽이나 오른쪽으로. 두 눈이 다 보이는 만큼만', 'Keep the phone still and turn only your head left or right, just far enough that both eyes still show', ja: 'スマホはそのまま、顔だけ左か右へ。両目が見える範囲で', zh: '手机不动，只把头转向左边或右边，转到两只眼睛都还看得见为止', tw: '手機不動，只把頭轉向左邊或右邊，轉到兩隻眼睛都還看得見為止'),
                  path: _pose,
                  action: _pose == null ? tr('찍기', 'Take', ja: '撮る', zh: '拍摄', tw: '拍攝') : tr('다시 찍기', 'Retake', ja: '撮り直す', zh: '重拍', tw: '重拍'),
                  onTap: photoVerify.busy || _front == null ? null : () => _shoot(true),
                ),
              ],
              if (_message != null)
                Container(
                  margin: const EdgeInsets.only(top: 6, bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: _failed ? AppColors.coralSoft : AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14)),
                  child: Text(_message!,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: _failed ? AppColors.coralDeep : AppColors.ink)),
                ),
              if (hasPhoto && !done)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: photoVerify.busy
                      ? const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2.5)))
                      : GradientButton(
                          label: tr('인증하기', 'Verify', ja: '認証する', zh: '开始认证', tw: '開始認證'),
                          enabled: _front != null && _pose != null,
                          onTap: _front != null && _pose != null ? _submit : null,
                        ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _step({
    required int n,
    required String title,
    required String sub,
    required String? path,
    required String action,
    required VoidCallback? onTap,
    String? badge,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: path != null
                ? Image.file(File(path), width: 64, height: 64, fit: BoxFit.cover)
                : Container(
                    width: 64,
                    height: 64,
                    color: AppColors.surfaceAlt,
                    alignment: Alignment.center,
                    child: Text('$n', style: AppType.serif(22).copyWith(color: AppColors.inkFaint)),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(child: Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink))),
                  if (badge != null) ...[
                    const SizedBox(width: 8),
                    Tag(text: badge, color: photoVerify.verified ? AppColors.teal : AppColors.inkFaint, filled: photoVerify.verified),
                  ],
                ]),
                const SizedBox(height: 3),
                Text(sub, style: const TextStyle(fontSize: 12, height: 1.35, color: AppColors.inkSoft)),
              ],
            ),
          ),
          TextButton(
            onPressed: onTap,
            child: Text(action, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
