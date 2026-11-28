import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/ui_kit.dart';

/// Stylised, abstract "city map" — soft landmass blobs, a grid of streets and
/// language-partner count pins. No external map SDK; purely painted so it
/// always renders and stays on-brand.
class TravelMap extends StatelessWidget {
  const TravelMap({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final pins = _pins(c.biggest);
      return Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _MapPainter()),
          ),
          for (final pin in pins)
            Positioned(left: pin.$1.dx - 22, top: pin.$1.dy - 40, child: _Pin(count: pin.$2)),
          // Search bar.
          Positioned(
            top: 14,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppColors.cardShadow,
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, size: 19, color: AppColors.inkFaint),
                  const SizedBox(width: 10),
                  Text('도시로 검색해 친구를 찾기 — 예: Seoul, Tokyo',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ),
          // My location FAB.
          Positioned(
            right: 16,
            bottom: 24,
            child: Tappable(
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.cardShadow,
                ),
                child: const Icon(Icons.my_location_rounded, color: AppColors.coral, size: 22),
              ),
            ),
          ),
          // Legend.
          Positioned(
            left: 16,
            bottom: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: AppColors.softShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle)),
                  const SizedBox(width: 7),
                  Text('학습 파트너 위치', style: AppType.micro),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  List<(Offset, int)> _pins(Size size) {
    final rnd = math.Random(7);
    return [
      (Offset(size.width * 0.30, size.height * 0.34), 3),
      (Offset(size.width * 0.62, size.height * 0.26), 1),
      (Offset(size.width * 0.74, size.height * 0.52), 5),
      (Offset(size.width * 0.46, size.height * 0.58), 2),
      (Offset(size.width * 0.22, size.height * 0.66), 1),
      (Offset(size.width * 0.58, size.height * 0.74), 4),
      (Offset(size.width * 0.83, size.height * 0.78), rnd.nextInt(3) + 1),
    ];
  }
}

class _Pin extends StatelessWidget {
  const _Pin({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(color: AppColors.ink.withValues(alpha: 0.28), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_rounded, color: Colors.white, size: 14),
                const SizedBox(width: 3),
                Text('$count', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          // Pointer.
          Transform.translate(
            offset: const Offset(0, -2),
            child: CustomPaint(size: const Size(12, 8), painter: _PointerPainter()),
          ),
        ],
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.ink;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Water / base.
    final base = Paint()..color = const Color(0xFFDCE6EC);
    canvas.drawRect(Offset.zero & size, base);

    // Landmass blobs.
    final land = Paint()..color = const Color(0xFFEDF1E8);
    void blob(double cx, double cy, double rx, double ry) {
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx, height: ry), land);
    }

    blob(size.width * 0.28, size.height * 0.40, size.width * 0.7, size.height * 0.6);
    blob(size.width * 0.78, size.height * 0.62, size.width * 0.6, size.height * 0.7);
    blob(size.width * 0.55, size.height * 0.20, size.width * 0.5, size.height * 0.4);

    // Parks (soft green).
    final park = Paint()..color = const Color(0xFFD7E8C9);
    void green(double cx, double cy, double rx, double ry) =>
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx, height: ry), park);
    green(size.width * 0.40, size.height * 0.52, 90, 70);
    green(size.width * 0.70, size.height * 0.36, 70, 60);

    // Street grid (subtle).
    final street = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 3;
    for (double x = 20; x < size.width; x += 56) {
      canvas.drawLine(Offset(x, 0), Offset(x + 30, size.height), street);
    }
    for (double y = 30; y < size.height; y += 64) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 20), street);
    }

    // A couple of "major roads".
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.5), Offset(size.width, size.height * 0.38), road);
    canvas.drawLine(Offset(size.width * 0.5, 0), Offset(size.width * 0.62, size.height), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
