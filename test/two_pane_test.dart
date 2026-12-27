// 접고 펴기(너비 바꾸기)에도 두 화면 뼈대가 상태를 잃지 않는지 — 2026-12-27.
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talkverse/widgets/two_pane.dart';

class _Master extends StatefulWidget {
  const _Master();
  @override
  State<_Master> createState() => _MasterState();
}

int masterInits = 0;

class _MasterState extends State<_Master> {
  @override
  void initState() {
    super.initState();
    masterInits++;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        resizeToAvoidBottomInset: !isTwoPane(context),
        body: Column(children: [
          const TextField(key: Key('master-field')),
          TextButton(
            key: const Key('open'),
            onPressed: () => openScreen(context, (_) => const _Room()),
            child: const Text('open room'),
          ),
        ]),
      );
}

class _Room extends StatelessWidget {
  const _Room();
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('room')),
        body: Column(children: [
          const TextField(key: Key('room-field')),
          TextButton(
            key: const Key('deeper'),
            onPressed: () => openScreen(context, (_) => const Scaffold(body: Text('deeper screen'))),
            child: const Text('go deeper'),
          ),
        ]),
      );
}

Future<void> size(WidgetTester t, double w, double h) async {
  await t.binding.setSurfaceSize(Size(w, h));
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  await t.pumpAndSettle();
}

String textOf(WidgetTester t, String key) =>
    t.widget<EditableText>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(EditableText))).controller.text;

void main() {
  setUp(() => masterInits = 0);

  Future<void> boot(WidgetTester t, double w, double h) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    addTearDown(t.view.reset);
    await t.binding.setSurfaceSize(Size(w, h));
    t.view.physicalSize = Size(w, h);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(const MaterialApp(home: TwoPane(master: _Master())));
    await t.pumpAndSettle();
  }

  testWidgets('room and typed text survive fold and unfold', (t) async {
    await boot(t, 800, 900);
    expect(isTwoPane(t.element(find.byType(_Master))), isTrue);
    expect(twoPaneNow.value, isTrue);
    expect(detailDepth.value, 0);

    await t.enterText(find.byKey(const Key('master-field')), 'left draft');
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    expect(detailDepth.value, 1);
    await t.enterText(find.byKey(const Key('room-field')), 'hello draft');
    // 넓을 때: 방은 오른쪽 칸, 탭 화면은 그대로 보인다.
    expect(t.getTopLeft(find.byType(_Room)).dx, 321);
    expect(t.getSize(find.byType(_Room)).width, 479);
    expect(t.getSize(find.byType(_Master)).width, 320);
    expect(find.byKey(const Key('open')).hitTestable(), findsOneWidget);

    await size(t, 400, 900); // 접기
    expect(isTwoPane(t.element(find.byType(_Room))), isFalse);
    expect(find.byType(_Room), findsOneWidget);
    expect(textOf(t, 'room-field'), 'hello draft');
    expect(t.getTopLeft(find.byType(_Room)).dx, 0);
    expect(t.getSize(find.byType(_Room)).width, 400);
    // 탭 화면은 덮여서 안 보이지만 상태는 남아 있다.
    expect(find.byKey(const Key('open')), findsNothing);
    expect(find.byKey(const Key('open'), skipOffstage: false), findsOneWidget);

    await size(t, 800, 900); // 펴기
    expect(find.byType(_Room), findsOneWidget);
    expect(textOf(t, 'room-field'), 'hello draft');
    expect(textOf(t, 'master-field'), 'left draft');
    expect(t.getTopLeft(find.byType(_Room)).dx, 321);
    expect(masterInits, 1, reason: '탭 화면이 다시 만들어지면 안 된다');
    expect(detailDepth.value, 1);
  });

  testWidgets('room opened while folded lands in the right pane after unfolding', (t) async {
    await boot(t, 400, 900);
    expect(isTwoPane(t.element(find.byType(_Master))), isFalse);
    // 비어 있는 오른쪽 내비게이터가 터치를 막지 않는다.
    await t.enterText(find.byKey(const Key('master-field')), 'typed while folded');
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    expect(find.byType(_Room), findsOneWidget);
    expect(t.getSize(find.byType(_Room)).width, 400);
    await t.enterText(find.byKey(const Key('room-field')), 'narrow draft');

    await size(t, 800, 900);
    expect(t.getTopLeft(find.byType(_Room)).dx, 321);
    expect(textOf(t, 'room-field'), 'narrow draft');
    expect(textOf(t, 'master-field'), 'typed while folded');
    expect(find.byKey(const Key('open')).hitTestable(), findsOneWidget);
    expect(masterInits, 1);
  });

  testWidgets('system back pops the detail navigator first, at narrow width too', (t) async {
    await boot(t, 400, 900);
    await t.tap(find.byKey(const Key('open')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('deeper'))); // 오른쪽 화면 안에서 열면 그 위에 쌓인다
    await t.pumpAndSettle();
    expect(detailDepth.value, 2);
    expect(find.text('deeper screen'), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(detailDepth.value, 1);
    expect(find.byType(_Room), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(detailDepth.value, 0);
    expect(find.byType(_Room), findsNothing);
    expect(find.byKey(const Key('open')).hitTestable(), findsOneWidget);

    // openDetail: context 없이 열기.
    openDetail<void>((_) => const _Room());
    await t.pumpAndSettle();
    expect(find.byType(_Room), findsOneWidget);
    closeDetail();
    await t.pumpAndSettle();
    expect(detailDepth.value, 0);
  });

  testWidgets('phone landscape 844x390 is single pane; placeholder follows the tab', (t) async {
    await boot(t, 844, 390);
    expect(isTwoPane(t.element(find.byType(_Master))), isFalse);
    expect(t.getSize(find.byType(_Master)).width, 844);
    expect(find.byIcon(Icons.mode_comment_outlined), findsNothing);

    await size(t, 1000, 700);
    expect(isTwoPane(t.element(find.byType(_Master))), isTrue);
    expect(t.getSize(find.byType(_Master)).width, 400);
    expect(find.byIcon(Icons.mode_comment_outlined), findsOneWidget);
    currentTab.value = 2;
    await t.pump();
    expect(find.byIcon(Icons.travel_explore_outlined), findsOneWidget);
    currentTab.value = 0;
    expect(masterInits, 1);
  });

  test('split position', () {
    const mq = MediaQueryData(size: Size(700, 900));
    expect(paneSplitOf(mq).wide, isTrue);
    expect(paneSplitOf(mq).start, 349); // 720 미만은 절반
    expect(paneSplitOf(const MediaQueryData(size: Size(639, 900))).wide, isFalse);
    expect(paneSplitOf(const MediaQueryData(size: Size(900, 479))).wide, isFalse);
    expect(paneSplitOf(const MediaQueryData(size: Size(1400, 900))).start, 400);
    const hinge = MediaQueryData(size: Size(900, 800), displayFeatures: [
      DisplayFeature(
          bounds: Rect.fromLTWH(440, 0, 20, 800), type: DisplayFeatureType.hinge, state: DisplayFeatureState.postureFlat),
    ]);
    expect(paneSplitOf(hinge).start, 440);
    expect(paneSplitOf(hinge).gap, 20);
  });

  testWidgets('HeroSplit keeps its child state across width and orientation changes', (t) async {
    addTearDown(() => t.binding.setSurfaceSize(null));
    addTearDown(t.view.reset);
    await t.binding.setSurfaceSize(const Size(400, 900));
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(const MaterialApp(home: HeroSplit(child: _Master())));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('master-field')), 'step 3 name');
    for (final s in const [Size(700, 900), Size(1000, 700), Size(700, 1000), Size(400, 900)]) {
      await size(t, s.width, s.height);
      expect(textOf(t, 'master-field'), 'step 3 name', reason: '$s');
    }
    expect(masterInits, 1);
  });
}
