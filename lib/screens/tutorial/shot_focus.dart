import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// 기능 소개 장의 그림: 실제 앱 화면 + 그 기능 단추를 가리키는 화살표와 돋보기(2026-12-13 사용자
/// "소개 화면 앱 스크린샷에 돋보기·화살표로 그 기능 버튼을 강조한 그림을 보여 줘야").
/// [fx]·[fy] = 화면 그림 안에서 단추가 있는 자리(0~1). 그림은 `assets/tutorial/<ko|en>/<name>.jpg`
/// (아이폰 화면 460×1000 비율, tools/tutorial_shots.sh 로 다시 만든다).
class ShotFocus extends StatelessWidget {
  const ShotFocus({super.key, required this.asset, required this.fx, required this.fy, this.height = 380});
  final String asset;
  final double fx, fy, height;

  static const _ratio = 460 / 1000;
  static const _zoom = 2.3;

  @override
  Widget build(BuildContext context) {
    final h = height, w = h * _ratio;
    final lens = w * 0.62; // 돋보기 지름
    final focus = Offset(fx * w, fy * h);
    // 돋보기는 단추의 반대쪽(위·아래)으로, 가로는 그림 밖으로 조금 나가도 되게 둔다.
    final up = fy > 0.5;
    final right = fx < 0.5;
    final center = Offset(
      (focus.dx + (right ? 1 : -1) * w * 0.42).clamp(-w * 0.12, w * 1.12),
      focus.dy + (up ? -1 : 1) * h * 0.27,
    );
    final img = Image.asset(asset, width: w, height: h, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: w + lens * 0.5,
        height: h,
        child: Center(
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.ink.withValues(alpha: 0.14), width: 1.5),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 22, offset: const Offset(0, 8))],
                  ),
                  child: ClipRRect(borderRadius: BorderRadius.circular(20.5), child: img),
                ),
                // 단추 둘레의 고리 + 돋보기까지의 화살표
                Positioned.fill(child: CustomPaint(painter: _ArrowPainter(focus: focus, lens: center, lensR: lens / 2, ringR: w * 0.085))),
                // 돋보기: 같은 그림을 키워 단추가 가운데 오게 잘라 보여 준다.
                Positioned(
                  left: center.dx - lens / 2,
                  top: center.dy - lens / 2,
                  child: Container(
                    width: lens,
                    height: lens,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      border: Border.all(color: AppColors.coral, width: 3.5),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 18, offset: const Offset(0, 6))],
                    ),
                    child: ClipOval(
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          Positioned(
                            left: (lens - 7) / 2 - fx * w * _zoom,
                            top: (lens - 7) / 2 - fy * h * _zoom,
                            child: Image.asset(asset, width: w * _zoom, height: h * _zoom, fit: BoxFit.fill, filterQuality: FilterQuality.high),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter({required this.focus, required this.lens, required this.lensR, required this.ringR});
  final Offset focus, lens;
  final double lensR, ringR;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..color = AppColors.coral
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(focus, ringR, Paint()..color = AppColors.coral.withValues(alpha: 0.16));
    canvas.drawCircle(focus, ringR, ring);
    final d = focus - lens;
    final len = d.distance;
    if (len <= lensR + ringR + 6) return;
    final u = d / len;
    final a = lens + u * (lensR + 2), b = focus - u * (ringR + 5);
    final line = Paint()
      ..color = AppColors.coral
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, b, line);
    final ang = math.atan2(u.dy, u.dx);
    const hl = 11.0;
    for (final s in [0.5, -0.5]) {
      canvas.drawLine(b, b - Offset(math.cos(ang + s), math.sin(ang + s)) * hl, line);
    }
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter o) => o.focus != focus || o.lens != lens;
}
