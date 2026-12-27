import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureType;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../l10n/tr.dart';
import '../theme/app_colors.dart';

/// 넓은 화면(아이패드·안드로이드 탭·펼친 접는 폰)에서 화면을 둘로 나눈다.
/// 왼쪽 = 탭 화면, 오른쪽 = 누른 것(대화방·리포트·복습 …).
///
/// 2026-12-27: 너비와 상관없이 **같은 모양의 트리**(Stack + 자리만 바뀌는 칸 둘)를 만든다 — 접고 펴거나
/// 돌려도 탭 화면·열린 방·쓰던 글이 그대로 남는다. 오른쪽 내비게이터는 항상 살아 있고, 좁을 때는
/// 화면이 쌓여 있는 동안만 전체 화면으로 왼쪽을 덮는다.
const double twoPaneMinWidth = 640;
const double twoPaneMinHeight = 480; // 폰 가로 화면(예: 844x390)은 한 화면

/// 오른쪽 화면의 내비게이터 — [TwoPane] 이 떠 있는 동안 항상 살아 있다(좁은 화면에서도).
final GlobalKey<NavigatorState> detailNavKey = GlobalKey<NavigatorState>();

/// 오른쪽 내비게이터에 쌓인 화면 수(바닥의 빈 화면은 세지 않는다).
ValueListenable<int> get detailDepth => _depth;
final ValueNotifier<int> _depth = ValueNotifier<int>(0);

/// 지금 두 화면으로 보이는지 — context 없이 들을 때(한 프레임 늦게 바뀐다). context 가 있으면 [isTwoPane].
ValueListenable<bool> get twoPaneNow => _wideNow;
final ValueNotifier<bool> _wideNow = ValueNotifier<bool>(false);

/// 지금 열려 있는 방(방 화면이 열 때 넣고 닫을 때 null) — 목록의 선택 표시용.
final ValueNotifier<String?> openRoomId = ValueNotifier<String?>(null);

/// 찾기 탭에서 오른쪽 칸이 비었을 때 그릴 것(지도) — 찾기 화면이 넣는다. 펼친 화면·태블릿에서 왼쪽 목록 + 오른쪽 지도가 된다.
final ValueNotifier<WidgetBuilder?> findDetail = ValueNotifier<WidgetBuilder?>(null);

/// 지금 보고 있는 탭의 뜻 번호(0 연습 · 1 채팅 · 2 찾기 · 3 나) — main_shell 이 넣는다.
final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

/// 맨 위 내비게이터에 무엇이든(시트·대화 상자·화면) 올라오면 값이 바뀐다 — 대화방의 안내 말풍선처럼
/// 따로 떠 있는 것이 시트의 어두운 막 위에 남지 않게 숨기는 데 쓴다(2026-12-13).
final ValueNotifier<int> rootPushed = ValueNotifier<int>(0);

class RootPushObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) rootPushed.value++;
  }
}

/// 두 화면으로 나누는 자리. [wide] 가 false 면 한 화면이고 [start] 는 전체 너비.
@immutable
class PaneSplit {
  final bool wide;
  final double start; // 탭 화면 쪽(글 방향의 시작 쪽) 너비
  final double gap; // 구분선·경첩 너비
  const PaneSplit(this.wide, this.start, this.gap);
}

/// 두 화면이 되는 조건과 나누는 자리를 한곳에서 정한다:
/// 너비 640 이상 **이고** 높이 480 이상. 세로 접힘·경첩이 있으면 그 선, 없으면 너비 720 미만은 절반,
/// 그 밖에는 40%(320~400).
PaneSplit paneSplitOf(MediaQueryData mq, [TextDirection dir = TextDirection.ltr]) {
  final w = mq.size.width, h = mq.size.height;
  if (w < twoPaneMinWidth || h < twoPaneMinHeight) return PaneSplit(false, w, 0);
  for (final f in mq.displayFeatures) {
    final vertical = f.bounds.height >= h * 0.9 && f.bounds.left > 200 && f.bounds.right < w - 200;
    if (vertical && (f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold)) {
      final start = dir == TextDirection.rtl ? w - f.bounds.right : f.bounds.left;
      return PaneSplit(true, start, math.max(1, f.bounds.width));
    }
  }
  if (w < 720) return PaneSplit(true, ((w - 1) / 2).floorToDouble(), 1);
  return PaneSplit(true, (w * 0.40).clamp(320.0, 400.0), 1);
}

/// 지금 두 화면인지. 칸 안(자기 칸 너비를 화면 너비로 보는 곳)에서 불러도 창 전체 기준으로 답한다.
bool isTwoPane(BuildContext context) {
  final scope = context.dependOnInheritedWidgetOfExactType<_PaneScope>();
  if (scope != null) return scope.wide;
  return paneSplitOf(MediaQuery.of(context)).wide;
}

class _PaneScope extends InheritedWidget {
  final bool wide;
  const _PaneScope({required this.wide, required super.child});
  @override
  bool updateShouldNotify(_PaneScope old) => old.wide != wide;
}

ModalRoute<dynamic>? _shellRoute; // TwoPane 이 놓인 화면(맨 위 내비게이터의 route)

/// 화면 열기 — 언제나 오른쪽 내비게이터에 연다(좁을 때는 전체 화면으로 덮이고, 펴면 같은 화면이 오른쪽 칸에 남는다).
/// 탭 화면에서 부르면 앞서 열려 있던 것을 닫고 열고, 오른쪽 화면 안에서 부르면 그 위에 쌓는다.
/// 셸 위에 따로 덮인 전체 화면(맨 위 내비게이터에 push 한 화면)에서 부르면 그 화면 위에 쌓는다(아래에 깔려 안 보이지 않게).
Future<T?> openScreen<T>(BuildContext context, WidgetBuilder builder) {
  final route = MaterialPageRoute<T>(builder: builder);
  final detail = detailNavKey.currentState;
  final here = Navigator.of(context);
  if (detail == null) return here.push<T>(route);
  if (here == detail) return detail.push<T>(route);
  final at = ModalRoute.of(context);
  if (_shellRoute != null && at is PageRoute && at != _shellRoute) return here.push<T>(route);
  return detail.pushAndRemoveUntil<T>(route, (r) => r.isFirst);
}

/// context 없이 오른쪽 내비게이터에 화면을 쌓는다(내비게이터 자신의 context 만 들고 있는 곳용).
/// [clear] 면 앞서 열려 있던 것을 닫고 연다. 셸이 아직 없으면 아무것도 하지 않고 null.
Future<T?> openDetail<T>(WidgetBuilder builder, {bool clear = false}) {
  final detail = detailNavKey.currentState;
  if (detail == null) return Future<T?>.value();
  final route = MaterialPageRoute<T>(builder: builder);
  return clear ? detail.pushAndRemoveUntil<T>(route, (r) => r.isFirst) : detail.push<T>(route);
}

/// 오른쪽에 열린 화면을 모두 닫는다.
void closeDetail() => detailNavKey.currentState?.popUntil((r) => r.isFirst);

/// 한 기둥으로 가운데 정렬(온보딩처럼 둘로 나눌 것이 없는 화면용). 너비와 상관없이 같은 모양의 트리.
class CenterColumn extends StatelessWidget {
  static const double cap = 600;
  final Widget child;
  final Color color;
  const CenterColumn({super.key, required this.child, this.color = AppColors.bg});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final narrow = mq.size.width <= cap;
    final w = narrow ? mq.size.width : cap;
    return ColoredBox(
      color: color,
      child: Center(
        child: SizedBox(
            width: w, child: _pane(mq, w, narrow ? mq.padding.left : 0, narrow ? mq.padding.right : 0, child)),
      ),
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

/// 오른쪽 내비게이터를 지켜본다: 쌓인 화면 수, 그리고 불투명한 화면이 다 올라와 탭 화면을 완전히 덮었는지.
class _DetailObserver extends NavigatorObserver {
  final List<Route<dynamic>> _stack = [];
  final ValueNotifier<bool> covered = ValueNotifier<bool>(false);
  bool _gesture = false;

  void _sync() {
    _depth.value = math.max(0, _stack.length - 1);
    // 밀어서 뒤로 가는 중이면 맨 위 화면은 덮은 것으로 치지 않는다(아래가 비쳐 보인다).
    final n = _gesture ? _stack.length - 1 : _stack.length;
    var c = false;
    for (var i = 1; i < n; i++) {
      final r = _stack[i];
      if (r is ModalRoute && r.opaque && r.animation?.status == AnimationStatus.completed) c = true;
    }
    covered.value = c;
  }

  void _status(AnimationStatus _) => _sync();

  void _add(Route<dynamic> r) {
    _stack.add(r);
    if (r is ModalRoute) r.animation?.addStatusListener(_status);
  }

  void _drop(Route<dynamic> r) {
    _stack.remove(r);
    if (r is ModalRoute) r.animation?.removeStatusListener(_status);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _add(route);
    _sync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _drop(route);
    _sync();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _drop(route);
    _sync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (oldRoute != null) _drop(oldRoute);
    if (newRoute != null) {
      if (i >= 0) {
        _stack.insert(i, newRoute);
        if (newRoute is ModalRoute) newRoute.animation?.addStatusListener(_status);
      } else {
        _add(newRoute);
      }
    }
    _sync();
  }

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _gesture = true;
    _sync();
  }

  @override
  void didStopUserGesture() {
    _gesture = false;
    _sync();
  }

  void dispose() {
    for (final r in _stack) {
      if (r is ModalRoute) r.animation?.removeStatusListener(_status);
    }
    _stack.clear();
    covered.dispose();
  }
}

class TwoPane extends StatefulWidget {
  /// 탭이 있는 화면(글 방향의 시작 쪽 칸).
  final Widget master;
  const TwoPane({super.key, required this.master});

  static bool wide(BuildContext context) => isTwoPane(context);

  @override
  State<TwoPane> createState() => _TwoPaneState();
}

class _TwoPaneState extends State<TwoPane> {
  final _observer = _DetailObserver();
  late final List<NavigatorObserver> _observers = [_observer];
  ModalRoute<dynamic>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _shellRoute = _route;
  }

  @override
  void dispose() {
    if (_shellRoute == _route) _shellRoute = null;
    _observer.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) => _depth.value = 0);
    super.dispose();
  }

  void _tellWide(bool wide) {
    if (_wideNow.value == wide) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _wideNow.value = wide;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    final split = paneSplitOf(mq, rtl ? TextDirection.rtl : TextDirection.ltr);
    final w = mq.size.width;
    final wide = split.wide;
    _tellWide(wide);
    final masterW = wide ? split.start : w;
    final detailW = wide ? math.max(0.0, w - split.start - split.gap) : w;
    // 칸마다 자기 너비를 화면 너비로 본다. 바깥쪽 안전 영역만 남긴다.
    final padStart = rtl ? mq.padding.right : mq.padding.left;
    final padEnd = rtl ? mq.padding.left : mq.padding.right;
    Widget pane(double width, double ps, double pe, Widget child) =>
        _pane(mq, width, rtl ? pe : ps, rtl ? ps : pe, child);

    return _PaneScope(
      wide: wide,
      child: Stack(
        children: [
          // 1) 탭 화면. 좁을 때 오른쪽 화면이 완전히 덮으면 그리지 않고 애니메이션도 멈춘다(상태는 그대로).
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: masterW,
            child: ValueListenableBuilder<bool>(
              valueListenable: _observer.covered,
              child: pane(masterW, padStart, wide ? 0 : padEnd, widget.master),
              builder: (_, covered, child) {
                final hidden = !wide && covered;
                return Offstage(offstage: hidden, child: TickerMode(enabled: !hidden, child: child!));
              },
            ),
          ),
          // 2) 구분선(경첩 자리). 좁을 때는 너비 0.
          PositionedDirectional(
            start: masterW,
            top: 0,
            bottom: 0,
            width: wide ? split.gap : 0,
            child: const ColoredBox(color: AppColors.line),
          ),
          // 3) 오른쪽 내비게이터 — 항상 살아 있다. 좁을 때는 전체 화면에 겹치고, 비어 있으면 터치를 아래로 보낸다.
          PositionedDirectional(
            start: wide ? masterW + split.gap : 0,
            top: 0,
            bottom: 0,
            width: detailW,
            child: ValueListenableBuilder<int>(
              valueListenable: _depth,
              child: pane(
                detailW,
                wide ? 0 : padStart,
                padEnd,
                // 시스템 뒤로 가기: 오른쪽에 열린 화면부터 닫는다(좁을 때도).
                NavigatorPopHandler(
                  onPopWithResult: (_) => detailNavKey.currentState?.maybePop(),
                  child: Navigator(
                    key: detailNavKey,
                    observers: _observers,
                    onGenerateRoute: (_) => PageRouteBuilder<void>(
                      opaque: false,
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                      pageBuilder: (_, _, _) => const _EmptyDetail(),
                    ),
                  ),
                ),
              ),
              builder: (_, depth, child) {
                final empty = !wide && depth == 0;
                return IgnorePointer(ignoring: empty, child: ExcludeSemantics(excluding: empty, child: child!));
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 오른쪽 내비게이터의 바닥 화면. 좁을 때는 아무것도 그리지 않고(아래 탭 화면이 보인다),
/// 넓을 때는 지금 탭에 맞는 안내를 보여 준다.
class _EmptyDetail extends StatelessWidget {
  const _EmptyDetail();

  @override
  Widget build(BuildContext context) {
    if (!isTwoPane(context)) return const SizedBox.expand();
    return ListenableBuilder(
      listenable: Listenable.merge([currentTab, findDetail]),
      builder: (context, _) {
        final tab = currentTab.value;
        final find = tab == 2;
        if (find && findDetail.value != null) return Material(color: AppColors.bg, child: findDetail.value!(context));
        return Material(
          color: AppColors.bg,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(find ? Icons.travel_explore_outlined : Icons.mode_comment_outlined,
                      size: 44, color: AppColors.inkFaint),
                  const SizedBox(height: 12),
                  Text(
                    find
                        ? tr('왼쪽에서 언어 친구를 골라 인사해 보세요', 'Pick a language partner on the left and say hello',
                            ja: '左から言語交換の相手を選んで、あいさつしてみましょう', zh: '在左侧选一位语伴，打个招呼吧', tw: '在左側選一位語伴，打個招呼吧')
                        : tr('왼쪽에서 대화나 수업을 골라 주세요', 'Pick a chat or lesson on the left',
                            ja: '左から会話やレッスンを選んでください', zh: '请在左侧选择对话或课程', tw: '請在左側選擇對話或課程'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


/// 온보딩처럼 한 기둥짜리 화면을 넓은 가로 화면에 맞춘다: 왼쪽은 그림과 한 줄 소개, 오른쪽은 내용.
/// 세로 태블릿(900 미만)은 가운데 한 기둥, 폰은 그대로.
/// 너비·방향과 상관없이 같은 모양의 트리(Row: 그림 칸 + 내용 칸)라서, 접고 펴거나 돌려도 [child] 의 상태가 남는다 —
/// 그림 칸의 너비만 0 과 남는 폭 사이에서 바뀐다.
class HeroSplit extends StatelessWidget {
  final Widget child;
  const HeroSplit({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width;
    final split = w >= 900 && w >= mq.size.height;
    final narrow = w <= CenterColumn.cap;
    final contentW = split ? (w * 0.5).clamp(480.0, 640.0) : (narrow ? w : CenterColumn.cap);
    final artW = split ? w - contentW : 0.0;
    return Material(
      color: AppColors.bg,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: artW, child: split ? _art(mq) : null),
          SizedBox(
            width: contentW,
            child: _pane(mq, contentW, split || !narrow ? 0 : mq.padding.left, split || narrow ? mq.padding.right : 0, child),
          ),
        ],
      ),
    );
  }

  Widget _art(MediaQueryData mq) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFFEFBF4)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Align(
              alignment: const Alignment(0, -0.25),
              child: Image.asset('assets/images/welcome_hero.jpg', fit: BoxFit.fitWidth),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(32 + mq.padding.left, 32 + mq.padding.top, 32, 40 + mq.padding.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  tr('외국인 친구와\n언어를 교환하세요.', 'Language exchange\nwith real people.',
                      ja: '世界の友達と\n言語交換しよう。', zh: '和外国朋友\n交换语言。', tw: '和外國朋友\n交換語言。'),
                  style: const TextStyle(
                      color: AppColors.ink, fontSize: 34, height: 1.18, fontWeight: FontWeight.w800, letterSpacing: -0.8),
                ),
              ],
            ),
          ),
        ],
      );
}
