import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Network image with a graceful, on-brand fallback.
///
/// While loading it shows a soft animated gradient; on error it renders a
/// deterministic colour gradient derived from the seed so the layout never
/// collapses (and looks intentional even offline).
class SmartImage extends StatelessWidget {
  const SmartImage({
    super.key,
    required this.url,
    this.seed = '',
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String url;
  final String seed;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      width: width,
      height: height,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _Placeholder(seed: seed.isEmpty ? url : seed, shimmer: true);
      },
      errorBuilder: (context, error, stack) =>
          _Placeholder(seed: seed.isEmpty ? url : seed),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.seed, this.shimmer = false});
  final String seed;
  final bool shimmer;

  @override
  Widget build(BuildContext context) {
    final hash = seed.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0xffffff);
    final rng = math.Random(hash);
    final hue = rng.nextDouble() * 360;
    final c1 = HSLColor.fromAHSL(1, hue, 0.32, 0.78).toColor();
    final c2 = HSLColor.fromAHSL(1, (hue + 40) % 360, 0.30, 0.62).toColor();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c1, c2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: shimmer
          ? const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white70,
                ),
              ),
            )
          : Center(
              child: Icon(
                Icons.location_city_rounded,
                color: Colors.white.withValues(alpha: 0.55),
                size: 30,
              ),
            ),
    );
  }
}
