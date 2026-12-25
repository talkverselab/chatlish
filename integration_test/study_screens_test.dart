// 처방 문제·대화 전 준비 카드·외국어 일기 화면 점검(2026-12-25). 온보딩을 건너뛰고 세 화면만 돈다 — tools/study_shots_android.sh 로 돌린다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talkverse/data/bot_repository.dart';
import 'package:talkverse/l10n/study_strings.dart';
import 'package:talkverse/l10n/tr.dart';
import 'package:talkverse/main.dart' as app;
import 'package:talkverse/screens/diary/diary_screen.dart';
import 'package:talkverse/screens/home/main_shell.dart';
import 'package:talkverse/screens/learn/learn_screen.dart';
import 'package:talkverse/screens/profile/report_screen.dart';
import 'package:talkverse/services/chatlish_api.dart';
import 'package:talkverse/services/report_service.dart';
import 'package:talkverse/state/app_state.dart';

const req = String.fromEnvironment('SHOT_REQ');

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('study screens', (tester) async {
    Future<void> idle(int ms) async {
      final end = DateTime.now().add(Duration(milliseconds: ms));
      while (DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<bool> waitFor(Finder f, [int s = 20]) async {
      final end = DateTime.now().add(Duration(seconds: s));
      while (f.evaluate().isEmpty && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      return f.evaluate().isNotEmpty;
    }

    // ignore: avoid_print
    void note(String s) => print('NOTE $s');
    Future<void> shot(String n) async {
      await idle(500);
      final f = File('$req/$n')..createSync(recursive: true);
      final end = DateTime.now().add(const Duration(seconds: 20));
      while (f.existsSync() && DateTime.now().isBefore(end)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tapOn(Finder f) async {
      expect(await waitFor(f), true, reason: 'not found: $f');
      await tester.ensureVisible(f.first);
      await idle(200);
      await tester.tap(f.first, warnIfMissed: false);
      await idle(500);
    }

    Future<bool> scrollTo(Finder f, Finder within) async {
      for (var i = 0; i < 45 && f.evaluate().isEmpty; i++) {
        await tester.drag(within, const Offset(0, -350), warnIfMissed: false);
        await idle(120);
      }
      if (f.evaluate().isEmpty) return false;
      await tester.ensureVisible(f.first);
      await idle(300);
      return true;
    }

    NavigatorState nav() => tester.state<NavigatorState>(find.byType(Navigator).first);
    Future<void> home() async {
      nav().popUntil((r) => r.isFirst);
      await idle(700);
    }

    final sp = await SharedPreferences.getInstance();
    for (final k in sp.getKeys().toList()) {
      if (!k.startsWith('account_')) await sp.remove(k);
    }
    await sp.setBool('tutorial_seen_v2', true);
    await sp.setString('app_state_v1', jsonEncode({'native': 'ko', 'target': 'en', 'targets': ['en'], 'levels': {'en': 'A2'}, 'level': 'A2', 'goals': [], 'onboarded': true, 'segAsked': true}));
    app.main();
    expect(await waitFor(find.byType(MainShell), 40), true);
    await idle(2500);
    shellTab.value = 0;
    await idle(800);
    final learn = find.descendant(of: find.byType(LearnScreen), matching: find.byType(Scrollable)).first;
    await shot('01_learn_tab');

    // 준비 카드
    Future<void> prep(String tag) async {
      var hit = 0;
      for (final b in BotRepository.all.where((b) => !b.isCoach && b.lang == appState.targetLang).take(3)) {
        final ctx = tester.element(find.byType(LearnScreen));
        // ignore: use_build_context_synchronously, unawaited_futures
        showBotPreview(ctx, b);
        final ok = await waitFor(find.byKey(const ValueKey('prep_card')), 12);
        if (ok) hit++;
        if (ok && hit == 1) await shot('${tag}_prep_card');
        await home();
      }
      note('$tag prep cards $hit/3');
    }

    await prep('02');

    // 일기: 글감 → 쓰기 → 교정 → 처방 문제 → 두 번째 편은 무료 한도
    final tile = find.byKey(const Key('learn_diary'));
    expect(await scrollTo(tile, learn), true);
    await tapOn(tile);
    final cards = find.descendant(of: find.byType(DiaryScreen), matching: find.text(sl('diary_other')));
    note('prompts loaded=${await waitFor(cards)}');
    await shot('03_diary_pick');
    final st = find.descendant(of: find.byType(DiaryScreen), matching: find.byType(ListView));
    final first = find.descendant(of: st, matching: find.byWidgetPredicate((w) => w is Text && w.style?.fontSize == 15.5));
    await tapOn(first);
    await shot('04_diary_write');
    Future<void> write(String t) async {
      tester.widget<TextField>(find.descendant(of: find.byType(DiaryScreen), matching: find.byType(TextField))).controller!.text = t;
      await idle(300);
      await tapOn(find.text(sl('diary_submit')));
    }

    await write('Hi');
    note('short notice=${find.text(sl('diary_short')).evaluate().isNotEmpty}');
    await write('Last weekend I go to Busan with my friend. We eated many seafood and the weather was very good. I want to going there again.');
    final t0 = DateTime.now();
    final got = await waitFor(find.text(sl('diary_fixed')), 60);
    note('corrected=$got ${DateTime.now().difference(t0).inSeconds}s');
    await shot('05_diary_result');
    final drillBtn = find.text(sl('drill_card'));
    note('drill button=${await scrollTo(drillBtn, st.first)}');
    await shot('06_diary_result_end');
    await tapOn(drillBtn);
    await waitFor(find.text(sl('show_answer')));
    await shot('07_drill_q');
    for (var i = 0; i < 5; i++) {
      await tapOn(find.text(sl('show_answer')));
      if (i == 0) await shot('08_drill_answer');
      await tapOn(find.text(i.isEven ? sl('got_it') : sl('again')));
    }
    note('drill done=${find.text(slScore(5, 3)).evaluate().isNotEmpty}');
    await shot('09_drill_done');
    await tapOn(find.text(sl('close')));
    await scrollTo(find.text(sl('diary_again')), st.first);
    await tapOn(find.text(sl('diary_again')));
    note('past list=${await waitFor(find.text(sl('diary_past')))}');
    await tapOn(find.text(sl('diary_free')));
    await write('Today I was study English at home and it was very fun time.');
    note('free limit=${await waitFor(find.text(sl('diary_limit_free')), 30)}');
    await shot('10_diary_limit');
    await home();

    // 리포트 약점 → 처방 문제 카드
    const mine = ['I go to Busan last weekend with my friend.', 'We eated a lot of seafood there.', 'The weather was very good and I am happy.', 'I want to going there again next month.',
      'My friend said she like the beach more than mountain.', 'We was tired but it was fun trip.', 'I am interesting in travel these days.', 'Do you have ever been to Korea?',
      'I think Busan is more better than Seoul for vacation.', 'Next time I will bring my camera for take pictures.'];
    Map<String, dynamic>? result;
    final s = await ChatlishApi.post('/report', {'targetLang': 'en', 'nativeLang': 'ko', 'level': 'A2', 'pro': false, 'tz': 540,
      'turns': [for (final m in mine) ...[{'mine': false, 'text': 'Oh really? Tell me more.'}, {'mine': true, 'text': m}]]});
    for (var i = 0; i < 30 && result == null; i++) {
      await idle(2000);
      final g = await ChatlishApi.post('/report/get', {'id': s['id']});
      if (g['status'] == 'done') result = (g['result'] as Map).cast<String, dynamic>();
      if (g['status'] == 'error') break;
    }
    note('report=${result != null} codes=${[for (final w in (result?['weaknesses'] as List? ?? const [])) (w as Map)['code']]}');
    if (result != null) {
      await reportService.debugSave('en', result);
      nav().push(MaterialPageRoute<void>(builder: (_) => const ReportScreen()));
      await idle(1500);
      final card = find.byKey(const ValueKey('report_drill'));
      final ok = await scrollTo(card, find.descendant(of: find.byType(ReportScreen), matching: find.byType(Scrollable)).first);
      note('report drill card=$ok');
      await shot('11_report_drill_card');
      if (ok) {
        await tapOn(card);
        note('report drill opens=${await waitFor(find.text(sl('show_answer')))}');
        await shot('12_report_drill');
      }
      await home();
    }

    // 아랍어 화면(오른쪽→왼쪽) + 한국어 배우기: 새 한국어 코치와 번역 문구
    appState.setNative('ar-eg');
    appState.setOnlyTarget('ko');
    await idle(1500);
    note('ui=$uiLang coach-ko=${BotRepository.all.any((b) => b.id == 'coach-ko-book')} coaches=${BotRepository.all.where((b) => b.isCoach).length}');
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.descendant(of: find.byType(LearnScreen), matching: find.byType(Scrollable)).first, const Offset(0, 1500), warnIfMissed: false);
      await idle(100);
    }
    await scrollTo(tile, find.descendant(of: find.byType(LearnScreen), matching: find.byType(Scrollable)).first);
    await shot('13_ar_learn_ko_coach');
    await prep('14_ar');
    await scrollTo(tile, find.descendant(of: find.byType(LearnScreen), matching: find.byType(Scrollable)).first);
    await tapOn(tile);
    await waitFor(find.text(sl('diary_other')));
    await shot('15_ar_diary');
    note('ALL DONE');
  }, timeout: const Timeout(Duration(minutes: 8)));
}
