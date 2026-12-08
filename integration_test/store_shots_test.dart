// App Store 스크린샷용 흐름(2026-12-08). 실행은 tools 없이:
//   flutter test integration_test/store_shots_test.dart -d <시뮬레이터 UDID> \
//     --dart-define=SHOT_REQ=<요청 폴더> --dart-define=CHAT_BACKEND=claude ...
// 화면마다 SHOT_REQ 폴더에 "<이름>" 파일을 만들고, 바깥 스크립트가
// `xcrun simctl io <udid> screenshot` 으로 찍은 뒤 그 파일을 지우면 다음으로 넘어간다.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:talkverse/data/bot_repository.dart';
import 'package:talkverse/main.dart' as app;
import 'package:talkverse/screens/learn/learn_screen.dart';
import 'package:talkverse/state/app_state.dart';

const reqDir = String.fromEnvironment('SHOT_REQ');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('store shots', (tester) async {
    Future<void> idle([int ms = 600]) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<bool> waitFor(Finder f, {int seconds = 20}) async {
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (DateTime.now().isBefore(end)) {
        if (f.evaluate().isNotEmpty) return true;
        await tester.pump(const Duration(milliseconds: 200));
      }
      return f.evaluate().isNotEmpty;
    }

    Future<void> tap(Finder f, {bool last = false}) async {
      expect(await waitFor(f), true, reason: 'not found: $f');
      await tester.tap(last ? f.last : f.first, warnIfMissed: false);
      await idle(700);
    }

    Future<void> shot(String name) async {
      await idle(900);
      // ignore: avoid_print
      print('SHOT $name');
      final f = File('$reqDir/$name');
      f.writeAsStringSync('x');
      final end = DateTime.now().add(const Duration(seconds: 30));
      while (f.existsSync() && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await idle(300);
    }

    void note(String s) {
      // ignore: avoid_print
      print('NOTE $s');
    }

    app.main();
    final wide = tester.view.physicalSize.width / tester.view.devicePixelRatio >= 640;
    note('wide=$wide size=${tester.view.physicalSize} dpr=${tester.view.devicePixelRatio}');

    // 1 시작 화면
    expect(await waitFor(find.text('시작하기'), seconds: 40), true);
    await idle(1500);
    await shot('01_welcome');

    // 온보딩
    await tap(find.text('시작하기'));
    await idle(800);
    await shot('x1_onboarding_lang');
    await tap(find.text('계속')); // 모국어 한국어
    await tap(find.text('계속')); // 학습 영어
    await tap(find.text('일상대화하기'));
    await tap(find.text('회화실력늘리기'));
    await tap(find.text('계속'));
    await tap(find.text('계속')); // 수준
    await shot('x2_onboarding_mbti');
    final skip = find.text('잘 모르겠어요 · 건너뛰기');
    expect(await waitFor(skip), true);
    await tester.ensureVisible(skip);
    await idle(300);
    await tap(skip);
    await shot('x3_onboarding_partner');
    await tap(find.text('시작하기'), last: true);
    await idle(2000);

    final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
    Future<void> leaveRoom() async {
      if (!wide && back.evaluate().isNotEmpty) {
        await tester.tap(back.last, warnIfMissed: false);
        await idle(900);
      }
    }

    await leaveRoom();

    // 2 학습 탭
    await tap(find.byIcon(Icons.school_outlined));
    await idle(2500); // 얼굴 사진 받기
    await shot('02_learn');

    final learnScroll = find.descendant(of: find.byType(LearnScreen), matching: find.byType(Scrollable)).first;
    Future<bool> bringUp(Finder f) async {
      for (var i = 0; i < 40 && f.evaluate().isEmpty; i++) {
        await tester.drag(learnScroll, const Offset(0, -250));
        await idle(250);
      }
      if (f.evaluate().isEmpty) return false;
      await tester.ensureVisible(f.first);
      await idle(500);
      return true;
    }

    Future<void> toTop() async {
      for (var i = 0; i < 6; i++) {
        await tester.drag(learnScroll, const Offset(0, 1500));
        await idle(200);
      }
    }

    // 앱과 같은 순서로 친구·코치를 고른다.
    final now = DateTime.now();
    final friends = BotRepository.all.where((b) => !b.isCoach && b.lang == appState.targetLang).toList()
      ..shuffle(Random(now.year * 1000 + now.month * 50 + now.day));
    final friend = friends.first;
    note('friend=${friend.id} ${friend.name}');

    final transl = find.text('번역 보기');
    final hide = find.text('번역 숨기기');
    int partnerMsgs() => transl.evaluate().length + hide.evaluate().length;

    Future<bool> sendAndWait(String text, {int seconds = 60}) async {
      final before = partnerMsgs();
      await tester.enterText(find.byType(TextField).last, text);
      await idle(500);
      await tester.tap(find.byIcon(Icons.arrow_upward_rounded).last, warnIfMissed: false);
      final end = DateTime.now().add(Duration(seconds: seconds));
      while (partnerMsgs() <= before && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      final ok = partnerMsgs() > before;
      await idle(ok ? 9000 : 500); // 스트리밍이 끝날 때까지
      FocusManager.instance.primaryFocus?.unfocus();
      if (wide) await toTop(); // 두 화면: 왼쪽 목록을 맨 위로 돌려놓고 찍는다
      await idle(600);
      return ok;
    }

    // 3 친구 소개 시트
    final friendRow = find.text('${friend.name} · ${friend.place}');
    if (await bringUp(friendRow)) {
      await tester.tap(friendRow.first, warnIfMissed: false);
      await idle(1500);
      await shot('03_friend_profile');
      await tap(find.text('대화 연습 시작'));
      await idle(1500);

      // 4 친구 대화
      final ok = await sendAndWait('Hi! What did you do last weekend?');
      note('friend reply=$ok');
      if (ok) {
        await shot('04_friend_chat');
        // 5 번역
        await tester.tap(transl.last, warnIfMissed: false);
        await idle(8000);
        await shot('05_friend_chat_translation');
      }
      // 6 AI 추천
      final sparkle = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_SparkleButton');
      await tester.tap(sparkle.last, warnIfMissed: false);
      await idle(1500);
      await shot('x4_suggestion_loading');
      final got = await waitFor(find.text('B2'), seconds: 65);
      note('suggestion=$got fail=${find.textContaining('추천을 만들지 못했어요').evaluate().isNotEmpty}');
      if (got) {
        await idle(1200);
        await shot('06_ai_suggestion');
        await idle(4000); // 다이내믹 아일랜드가 찍힌 경우에 대비해 한 장 더
        await shot('x7_ai_suggestion_again');
      } else {
        await shot('x5_suggestion_failed');
      }
      await tester.tap(sparkle.last, warnIfMissed: false);
      await idle(800);
      await leaveRoom();
    } else {
      note('friend row not found');
    }

    // 7 코치 수업
    await toTop();
    final pool = BotRepository.all.where((b) => b.isCoach && b.lang == appState.targetLang).toList();
    int rank(Bot b) {
      if (b.level.isNotEmpty) return b.level == appState.level ? 0 : 3;
      if (b.goal.isNotEmpty && appState.goals.contains(b.goal)) return 1;
      return 2;
    }

    final order = {for (var i = 0; i < pool.length; i++) pool[i].id: i};
    pool.sort((a, b) => rank(a) != rank(b) ? rank(a).compareTo(rank(b)) : order[a.id]!.compareTo(order[b.id]!));
    final coach = pool.first;
    note('coach=${coach.id} ${coach.name}');
    final coachRow = find.text('${coach.name} · ${coach.job}');
    if (await bringUp(coachRow)) {
      await tester.tap(coachRow.first, warnIfMissed: false);
      await idle(1500);
      await shot('x6_coach_profile');
      await tap(find.text('수업 시작'));
      await idle(2000);
      final ok = await sendAndWait("Hi! I'm ready. Let's start today's lesson.", seconds: 75);
      note('coach reply=$ok');
      if (ok) await shot('07_coach_lesson');
      await leaveRoom();
    } else {
      note('coach row not found');
    }
    await toTop();

    // 9 프로필 탭 → 8 구독 시트
    await tap(find.byIcon(Icons.person_outline_rounded));
    await idle(1200);
    await shot('09_profile');
    final up = find.text('Upgrade');
    if (await waitFor(up, seconds: 5)) {
      await tester.tap(up.first, warnIfMissed: false);
      await idle(3500);
      await shot('08_subscription');
    } else {
      note('Upgrade not found');
    }
    await idle(500);
  }, timeout: Timeout.none);
}
