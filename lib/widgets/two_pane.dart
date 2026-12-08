import 'dart:ui' show DisplayFeatureType;
import 'package:flutter/material.dart';
import '../l10n/tr.dart';
import '../theme/app_colors.dart';

/// 넓은 화면(아이패드·안드로이드 탭·펼친 접는 폰)에서 화면을 둘로 나눈다.
/// 왼쪽 = 탭(학습·대화·프로필), 오른쪽 = 누른 것(대화방·리포트·복습 …).
/// 폰(좁은 화면)에서는 예전처럼 한 화면 위에 쌓는다.
const double twoPaneMinWidth = 640;

/// 오른쪽 화면의 내비게이터 — 두 화면일 때만 살아 있다.
final GlobalKey<NavigatorState> detailNavKey = GlobalKey<NavigatorState>();

/// 화면 열기. 두 화면이면 오른쪽에(앞서 열려 있던 것은 닫고), 아니면 지금 화면 위에.
/// 오른쪽 화면 안에서 부르면 그 위에 쌓는다.
Future<T?> openScreen<T>(BuildContext context, WidgetBuilder builder) {
  final route = MaterialPageRoute<T>(builder: builder);
  final detail = detailNavKey.currentState;
  final here = Navigator.of(context);
  if (detail != null && here != detail) {
    return detail.pushAndRemoveUntil<T>(route, (r) => r.isFirst);
  }
  return here.push<T>(route);
}

/// 한 기둥으로 가운데 정렬(온보딩처럼 둘로 나눌 것이 없는 화면용).
class CenterColumn extends StatelessWidget {
  static const double cap = 600;
  final Widget child;
  final Color color;
  const CenterColumn({super.key, required this.child, this.color = AppColors.bg});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= cap) return child;
    return ColoredBox(
      color: color,
      child: Center(child: SizedBox(width: cap, child: _pane(mq, cap, 0, 0, child))),
    );
  }
}

Widget _pane(MediaQueryData mq, double width, double padLeft, double padRight, Widget child) => MediaQuery(
      data: mq.copyWith(
        size: Size(width, mq.size.height),
        padding: mq.padding.copyWith(left: padLeft, right: padRight),
        viewPadding: mq.viewPadding.copyWith(left: padLeft, right: padRight),
      ),
      child: ClipRect(child: child),
    );

class TwoPane extends StatelessWidget {
  /// 왼쪽(탭이 있는 화면).
  final Widget master;
  const TwoPane({super.key, required this.master});

  static bool wide(BuildContext context) => MediaQuery.of(context).size.width >= twoPaneMinWidth;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    if (w < twoPaneMinWidth) return master;
    // 접는 폰: 세로 접힘·경첩이 있으면 그 선에서 나눈다.
    double left = (w * 0.40).clamp(300.0, 400.0);
    double gap = 1;
    for (final f in mq.displayFeatures) {
      final vertical = f.bounds.height >= mq.size.height * 0.9 && f.bounds.left > 200 && f.bounds.right < w - 200;
      if (vertical && (f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold)) {
        left = f.bounds.left;
        gap = f.bounds.width < 1 ? 1 : f.bounds.width;
        break;
      }
    }
    final right = w - left - gap;
    return ColoredBox(
      color: AppColors.line,
      child: Row(
        children: [
          SizedBox(width: left, child: _pane(mq, left, mq.padding.left, 0, master)),
          SizedBox(width: gap),
          SizedBox(
            width: right,
            child: _pane(
              mq,
              right,
              0,
              mq.padding.right,
              // 안드로이드 뒤로 가기: 오른쪽에 열린 화면부터 닫는다.
              NavigatorPopHandler(
                onPopWithResult: (_) => detailNavKey.currentState?.maybePop(),
                child: Navigator(
                  key: detailNavKey,
                  onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => const _EmptyDetail()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.mode_comment_outlined, size: 44, color: AppColors.inkFaint),
            const SizedBox(height: 12),
            Text(
              tr('왼쪽에서 대화나 수업을 골라 주세요', 'Pick a chat or lesson on the left',
                  ja: '左から会話やレッスンを選んでください', zh: '请在左侧选择对话或课程', tw: '請在左側選擇對話或課程'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}
