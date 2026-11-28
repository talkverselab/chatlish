import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/app_colors.dart';
import 'smart_image.dart';

/// AI 친구·코치의 얼굴 사진 + 작은 "AI" 표시(2026-11-28).
///
/// 사진은 그림 생성 AI 로 만든 지어낸 인물이다. 실제 사람으로 오해하지 않도록 사진 위에 항상 AI 표시를 얹는다
/// (사용자 결정 "이름 옆에 항상 AI … 사진 위에도 작은 AI 표시"). 사진은 서버(talkverse.uk/chatlish/avatars/<id>.jpg)에서
/// 받고, 아직 없는 봇은 예전처럼 풍경 그림으로 대신한다.
class BotAvatar extends StatelessWidget {
  const BotAvatar({super.key, required this.botId, required this.size, this.radius});

  final String botId;
  final double size;
  final double? radius; // null = 원

  static String url(String id) => 'https://talkverse.uk/chatlish/avatars/$id.jpg';

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size / 2;
    final badge = (size * 0.3).clamp(11.0, 22.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(r),
            child: Image.network(
              url(botId),
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) =>
                  SmartImage(url: Img.city(botId, w: 240, h: 240), seed: botId, width: size, height: size),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              height: badge,
              padding: EdgeInsets.symmetric(horizontal: badge * 0.28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.circular(badge / 2),
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              child: Text('AI',
                  style: TextStyle(
                      fontSize: badge * 0.52, height: 1, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.2)),
            ),
          ),
        ],
      ),
    );
  }
}
