import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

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
      if (mounted) setState(() => _message = src == ImageSource.camera ? '카메라를 열지 못했어요' : '사진을 불러오지 못했어요');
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
          appBar: AppBar(title: const Text('사진인증'), backgroundColor: AppColors.bg, elevation: 0),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
            children: [
              Text('프로필 사진이 본인인지 확인해요', style: AppType.serif(20)),
              const SizedBox(height: 6),
              Text('셀카 두 장은 확인에만 쓰고 저장하지 않아요. 프로필 사진을 바꾸면 다시 인증해야 해요.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 20),
              _step(
                n: 1,
                title: '프로필 사진',
                sub: hasPhoto ? '얼굴이 잘 보이는 사진인지 확인해 주세요' : '얼굴이 잘 보이는 사진을 골라 주세요',
                path: photoVerify.photoPath,
                action: hasPhoto ? '바꾸기' : '고르기',
                onTap: photoVerify.busy ? null : _choosePhoto,
                badge: photoVerify.verified ? '인증됨' : photoVerify.inReview ? '검토 중' : null,
              ),
              if (hasPhoto && !done) ...[
                _step(
                  n: 2,
                  title: '정면 셀카',
                  sub: '밝은 곳에서 정면을 보고, 혼자만 나오게',
                  path: _front,
                  action: _front == null ? '찍기' : '다시 찍기',
                  onTap: photoVerify.busy ? null : () => _shoot(false),
                ),
                _step(
                  n: 3,
                  title: '고개를 옆으로 돌린 셀카',
                  sub: '폰은 그대로 두고 고개만 왼쪽이나 오른쪽으로. 두 눈이 다 보이는 만큼만',
                  path: _pose,
                  action: _pose == null ? '찍기' : '다시 찍기',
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
                          label: '인증하기',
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
                    Tag(text: badge, color: badge == '인증됨' ? AppColors.teal : AppColors.inkFaint, filled: badge == '인증됨'),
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
