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
import 'package:talkverse/l10n/tr.dart';
import 'package:talkverse/main.dart' as app;
import 'package:talkverse/screens/learn/learn_screen.dart';
import 'package:talkverse/services/account_service.dart';
import 'package:talkverse/services/people_service.dart';
import 'package:talkverse/services/chatlish_api.dart';
import 'package:talkverse/services/points_service.dart';
import 'package:talkverse/services/report_service.dart';
import 'package:talkverse/screens/points/points_strings.dart';
import 'package:talkverse/state/app_state.dart';
import 'package:talkverse/widgets/two_pane.dart';
import 'package:shared_preferences/shared_preferences.dart';

const reqDir = String.fromEnvironment('SHOT_REQ');
const shotNative = String.fromEnvironment('SHOT_NATIVE');
const shotTarget = String.fromEnvironment('SHOT_TARGET');

// 스토어용 견본(SHOT_DEMO): 실제 이용자가 화면에 찍히지 않게 언어 친구 목록·대화방을 지어낸 견본으로 채운다(서버에 아무것도 올리지 않는다).
const _demoPeople = {
  'en': [('Emma', 'F', 26, 'Toronto', 'CA', ['movies', 'travel', 'food']), ('James', 'M', 31, 'London', 'GB', ['music', 'sports']), ('Olivia', 'F', 24, 'Sydney', 'AU', ['photo', 'outdoor', 'animals']),
    ('Noah', 'M', 35, 'Dublin', 'IE', ['books', 'history']), ('Sophie', 'F', 29, 'Auckland', 'NZ', ['art', 'dance']), ('Ethan', 'M', 42, 'Chicago', 'US', ['tech', 'games'])],
  'es': [('Lucía', 'F', 26, 'Madrid', 'ES', ['movies', 'travel', 'food']), ('Mateo', 'M', 31, 'Ciudad de México', 'MX', ['music', 'sports']), ('Valentina', 'F', 24, 'Bogotá', 'CO', ['photo', 'outdoor', 'animals']),
    ('Diego', 'M', 35, 'Buenos Aires', 'AR', ['books', 'history']), ('Camila', 'F', 29, 'Santiago', 'CL', ['art', 'dance']), ('Javier', 'M', 42, 'Sevilla', 'ES', ['tech', 'games'])],
};
const _demoChat = {
  'en': ['Hi! I\'m Emma from Toronto 👋 I saw you like movies too.', 'Hi Emma! Yes, I watch movie every weekend.', 'Yes, I watch a movie every weekend.', 'What kind of movies do you like?'],
  'es': ['¡Hola! Soy Lucía, de Madrid 👋 Vi que también te gusta el cine.', '¡Hola Lucía! Sí, yo miro película cada fin de semana.', 'Sí, veo una película cada fin de semana.', '¿Qué tipo de películas te gustan?'],
};
String _demoKey() => appState.targetLang.startsWith('es') ? 'es' : 'en';
void installDemoPeople() {
  Map<String, dynamic>? me;
  final sent = <Map<String, dynamic>>[];
  Map<String, dynamic> person(int i) {
    final p = _demoPeople[_demoKey()]![i];
    return {'id': 'demo$i', 'name': p.$1, 'sex': p.$2, 'age': p.$3, 'city': p.$4, 'country': p.$5, 'interests': p.$6, 'zone': 'adult',
      'native': appState.targetLang, 'learning': appState.nativeLang, 'level': const ['A2', 'B1', 'A1', 'B1', 'A2', 'B2'][i],
      'avatar': i + 2, 'verified': true, 'active': i < 2 ? 'now' : (i < 4 ? 'today' : ''), 'match': 2};
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  PeopleService.demo = (path, body) {
    final base = {'profile': me, 'verifyRequired': true, 'limits': {'hellosToday': 0, 'hellosPerDay': 3}};
    switch (path) {
      case 'profile/set':
        me = {...body, 'id': 'me', 'zone': 'adult', 'verified': true, 'status': 'active', 'age': 30};
        return {...base, 'profile': me};
      case 'deck':
        return {'cards': [for (var i = 0; i < 6; i++) person(i)]};
      case 'hello':
        return {'matched': true, 'matchId': 'demoroom'};
      case 'matches':
        return {'matches': me == null ? [] : [{'id': 'demoroom', 'lastText': _demoChat[_demoKey()]![3], 'lastAt': now, 'unread': 0, 'lastMine': false, 'person': person(0)}], 'likesMe': 0};
      case 'msgs':
        final c = _demoChat[_demoKey()]!;
        final all = [
          {'id': 1, 'at': now - 240000, 'mine': false, 'text': c[0]},
          {'id': 2, 'at': now - 180000, 'mine': true, 'text': c[1]},
          {'id': 3, 'at': now - 120000, 'mine': false, 'text': '✏️ ${c[1]} ✅ ${c[2]}'},
          {'id': 4, 'at': now - 60000, 'mine': false, 'text': c[3]},
          ...sent,
        ];
        final after = (body['after'] as num?)?.toInt() ?? 0;
        return {'msgs': all.where((m) => (m['id'] as int) > after).toList(), 'open': true, 'peerRead': 2};
      case 'send':
        final m = {'id': 5 + sent.length, 'at': DateTime.now().millisecondsSinceEpoch, 'mine': true, 'text': '${body['text']}'};
        sent.add(m);
        return m;
      default:
        return path.startsWith('profile') ? base : <String, dynamic>{};
    }
  };
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('store shots', (tester) async {
    var req = reqDir;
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
      final f = File('$req/$name');
      f.parent.createSync(recursive: true); // 안드로이드는 앱 안 폴더라 처음엔 없다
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

    // M4 시뮬레이터에서 찍을 때(2026-12-21): 빌드는 한 번, 언어는 실행할 때 <SHOT_REQ>/<기기 UDID>/cfg("모국어 학습언어")에서 읽는다.
    // 앱을 지우지 않고 다시 돌리므로 계정(하루 30개 한도)만 남기고 저장 자료를 비운다.
    var nat = shotNative, tgt = shotTarget;
    final udid = Platform.environment['SIMULATOR_UDID'] ?? RegExp(r'Devices/([0-9A-Fa-f-]{36})').firstMatch('${Platform.environment['HOME']} ${Directory.systemTemp.path}')?.group(1) ?? '';
    if (udid.isNotEmpty && Directory('$reqDir/$udid').existsSync()) {
      req = '$reqDir/$udid';
      final cfg = File('$req/cfg');
      if (cfg.existsSync()) {
        final p = cfg.readAsStringSync().trim().split(RegExp(r'\s+'));
        if (p.length >= 2) { nat = p[0]; tgt = p[1]; }
      }
      final sp = await SharedPreferences.getInstance();
      for (final k in sp.getKeys().toList()) {
        if (!k.startsWith('account_')) await sp.remove(k);
      }
    }
    if (const bool.fromEnvironment('SHOT_DEMO')) installDemoPeople();
    app.main();
    // SHOT_NATIVE = 화면 언어가 될 모국어 코드(es-mx, pt-br, ja …), SHOT_TARGET = 학습 언어. 앱이 설정을 읽은 뒤 덮어쓴다.
    await tester.pump(const Duration(milliseconds: 1500));
    if (nat.isNotEmpty) appState.setNative(nat);
    if (tgt.isNotEmpty) appState.setOnlyTarget(tgt);
    await tester.pump(const Duration(milliseconds: 500));
    note('ui=$uiLang native=${appState.nativeLang} target=${appState.targetLang}');
    final wide = tester.view.physicalSize.width / tester.view.devicePixelRatio >= 640;
    note('wide=$wide size=${tester.view.physicalSize} dpr=${tester.view.devicePixelRatio}');

    // 1 시작 화면
    expect(await waitFor(find.text(tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始')), seconds: 40), true);
    await idle(1500);
    await shot('01_welcome');

    // 온보딩
    await tap(find.text(tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始')));
    await idle(800);
    await shot('x1_onboarding_lang');
    await tap(find.text(tr('계속', 'Continue', ja: '次へ', zh: '继续', tw: '繼續'))); // 모국어 한국어
    if (const bool.fromEnvironment('SHOT_MULTI')) {
      // 여러 언어 고르기: 영어(기본) + 일본어
      await tap(find.text('English').first);
      await tester.ensureVisible(find.text('日本語').first);
      await tap(find.text('日本語').first);
      await idle(500);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 600));
      await idle(600);
      note('langs=${appState.targetLangs} active=${appState.targetLang}');
      await shot('xm1_onboarding_multi');
    }
    await tap(find.text(tr('계속', 'Continue', ja: '次へ', zh: '继续', tw: '繼續'))); // 학습 영어
    await tap(find.text(tr('일상대화하기', 'Everyday conversation', ja: '日常会話', zh: '日常对话', tw: '日常對話')));
    await tap(find.text(tr('회화실력늘리기', 'Improve my speaking', ja: '会話力を伸ばす', zh: '提高口语', tw: '提升口說')));
    await tap(find.text(tr('계속', 'Continue', ja: '次へ', zh: '继续', tw: '繼續')));
    await shot('x3_onboarding_level');
    await tap(find.text(tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始')), last: true);
    await idle(2000);
    // 처음 사용 방법(튜토리얼): 첫 장(추천 문장)을 찍고 건너뛴다.
    final tutNext = find.byKey(const ValueKey('tutorial_next'));
    if (await waitFor(tutNext)) {
      await idle(800);
      await shot('x0_tutorial_ladder'); // 첫 장 = 추천 문장(사다리)
      // 나머지 장도 넘기며 찍는다(마지막 장의 단추는 닫기).
      for (var i = 1; i < 7; i++) {
        await tap(tutNext);
        await idle(700);
        if (tutNext.evaluate().isEmpty) break;
        await shot('x0_tutorial_p${i + 1}');
      }
      if (find.byKey(const ValueKey('tutorial_skip')).evaluate().isNotEmpty) await tap(find.byKey(const ValueKey('tutorial_skip')));
      await idle(2000);
    }

    final back = find.byIcon(Icons.arrow_back_ios_new_rounded);
    Future<void> leaveRoom() async {
      if (!wide && back.evaluate().isNotEmpty) {
        await tester.tap(back.last, warnIfMissed: false);
        await idle(900);
      }
    }

    await leaveRoom();

    // 2 학습 탭
    if (find.byIcon(Icons.school_outlined).evaluate().isNotEmpty) await tap(find.byIcon(Icons.school_outlined));
    await idle(2500); // 얼굴 사진 받기
    await shot('02_learn');

    if (const bool.fromEnvironment('SHOT_MULTI')) {
      await tap(find.byKey(const ValueKey('learn_lang')));
      await idle(900);
      await shot('xm2_lang_sheet');
      await tap(find.byKey(const ValueKey('lang_mine_ja')));
      await idle(2500);
      note('active=${appState.targetLang} level=${appState.level}');
      await shot('xm3_learn_ja');
      await tap(find.byKey(const ValueKey('learn_lang')));
      await idle(600);
      await tap(find.byKey(const ValueKey('lang_mine_en')));
      await idle(1500);
      note('active=${appState.targetLang} level=${appState.level}');
      await tap(find.byKey(const ValueKey('learn_search')));
      await idle(900);
      await shot('xm4_search');
      await tester.pageBack();
      await idle(800);
      await tap(find.byIcon(Icons.mode_comment_outlined));
      await idle(1200);
      await shot('xm5_chats');
      return;
    }

    if (const bool.fromEnvironment('SHOT_PRON')) {
      await tap(find.byKey(const ValueKey('learn_pron')));
      await idle(1200);
      await shot('xp1_pron');
      await tap(find.byKey(const ValueKey('pron_own')));
      await idle(600);
      await tester.enterText(find.byType(TextField).last, 'I usually go hiking with my friends on weekends.');
      await idle(300);
      await tap(find.byType(TextButton).last);
      await idle(600);
      await tap(find.byKey(const ValueKey('pron_mic')));
      final got = await waitFor(find.byKey(const ValueKey('pron_next')), seconds: 50);
      note('pron result=$got');
      await idle(800);
      await shot('xp2_pron_result');
      return;
    }

    // AI 친구 찾기(SHOT_SEARCH=1 일 때만 — 스토어 화면에는 안 넣음)
    if (const bool.fromEnvironment('SHOT_SEARCH')) {
      await tap(find.byKey(const ValueKey('learn_search')));
      await idle(800);
      await tester.enterText(find.byKey(const ValueKey('bot_search_field')), 'AI 챗봇');
      await idle(1500);
      await shot('x1_search_ai');
      await tester.enterText(find.byKey(const ValueKey('bot_search_field')), '음악 여자');
      await idle(1500);
      await shot('x2_search_music');
      await tester.enterText(find.byKey(const ValueKey('bot_search_field')), 'ENFP');
      await idle(1500);
      await shot('x3_search_enfp');
      // 추천 검색어 겹쳐 고르기(2026-12-13): 여자 → 내 또래(나이대 시트에서 20대) → 맨 앞 관심사 태그.
      await tester.enterText(find.byKey(const ValueKey('bot_search_field')), '');
      FocusManager.instance.primaryFocus?.unfocus();
      await idle(800);
      await shot('x4_chips');
      await tap(find.byKey(const ValueKey('chip_g:F')));
      await idle(600);
      await tap(find.byKey(const ValueKey('chip_a:me')));
      await idle(900);
      await shot('x5_seg_sheet');
      await tap(find.byKey(const ValueKey('seg_age_20')));
      await tap(find.byKey(const ValueKey('seg_sex_F')));
      await idle(400);
      await tap(find.byKey(const ValueKey('seg_save')));
      await idle(900);
      await shot('x6_chips_women_my_age');
      final tagChip = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('chip_t:'));
      if (tagChip.evaluate().isNotEmpty) {
        await tap(tagChip.first);
        await idle(900);
        await shot('x7_chips_plus_tag');
      }
      await tester.pageBack();
      await idle(1000);
    }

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

    final transl = find.text(tr('번역 보기', 'Show translation', ja: '翻訳を表示', zh: '显示翻译', tw: '顯示翻譯'));
    final hide = find.text(tr('번역 숨기기', 'Hide translation', ja: '翻訳を隠す', zh: '隐藏翻译', tw: '隱藏翻譯'));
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
    if (!const bool.fromEnvironment('SHOT_FAST')) { // SHOT_FAST=true 면 친구·코치·리포트 구간을 건너뛴다(언어 교환만 빨리 볼 때)
    if (await bringUp(friendRow)) {
      await tester.tap(friendRow.first, warnIfMissed: false);
      await idle(1500);
      await shot('03_friend_profile');
      await tap(find.text(tr('대화 연습 시작', 'Start chatting', ja: '会話練習を始める', zh: '开始对话练习', tw: '開始對話練習')));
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
      await tap(find.text(tr('수업 시작', 'Start lesson', ja: 'レッスン開始', zh: '开始上课', tw: '開始上課')));
      await idle(2000);
      final ok = await sendAndWait("Hi! I'm ready. Let's start today's lesson.", seconds: 75);
      note('coach reply=$ok');
      if (ok) await shot('07_coach_lesson');
      await leaveRoom();
    } else {
      note('coach row not found');
    }
    await toTop();

    // 홈페이지용 추가 화면: 학습 리포트 · 복습 카드 · 대화 탭
    for (final (icon, name) in [(Icons.bar_chart_rounded, 'xa_report'), (Icons.style_rounded, 'xb_cards')]) {
      final f = find.byIcon(icon);
      if (f.evaluate().isNotEmpty) {
        await tester.tap(f.first, warnIfMissed: false);
        await idle(2500);
        await shot(name);
        if (!wide) {
          if (back.evaluate().isNotEmpty) {
            await tester.tap(back.last, warnIfMissed: false);
          } else {
            tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          }
          await idle(1200);
        }
      } else {
        note('$name icon not found');
      }
    }
    final chatsTab = find.byIcon(Icons.mode_comment_outlined);
    if (chatsTab.evaluate().isNotEmpty) {
      await tester.tap(chatsTab.first, warnIfMissed: false);
      await idle(1800);
      await shot('xc_chats');
    } else {
      note('chats tab icon not found');
    }

    } // SHOT_FAST

    // 언어 교환(SHOT_PEOPLE=1 일 때만): 안내 → 프로필 만들기 화면 → (프로필은 서비스로 만든다) → 목록 → 운영팀 프로필 → 인사 → 대화방 → 신고 창
    if (const bool.fromEnvironment('SHOT_PEOPLE')) {
      note('people enabled=${account.peopleEnabled}');
      final pTab = find.byIcon(Icons.people_alt_rounded);
      final pTab2 = find.byIcon(Icons.people_alt_outlined);
      final tabF = pTab.evaluate().isNotEmpty ? pTab : pTab2;
      if (tabF.evaluate().isEmpty) {
        note('people tab not found');
      } else {
        await tester.tap(tabF.first, warnIfMissed: false);
        await idle(2500);
        await shot('p1_people_gate');
        final create = find.text(tr('프로필 만들기', 'Create profile', ja: 'プロフィールを作成', zh: '创建个人资料', tw: '建立個人檔案'));
        if (await waitFor(create, seconds: 8)) {
          await tester.ensureVisible(create.first);
          await tester.tap(create.first, warnIfMissed: false);
          await idle(1800);
          await shot('p2_profile_new');
          tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          await idle(800);
        } else {
          note('create profile button not found');
        }
        try {
          await people.saveProfile(
              name: 'Minsu', birthYm: 199505, native: appState.nativeLang, learning: appState.targetLang, level: appState.level,
              bio: 'Hello! I want to practice every day.', interests: const ['movies', 'hiking'], fluent: const [],
              country: 'KR', city: 'Seoul', avatar: 1, showMap: false, agreed: true);
          note('profile saved has=${people.hasProfile}');
        } catch (e) {
          note('profile save failed: $e');
        }
        // 넓은 화면: 오른쪽 칸에 앞에서 연 화면(플래시카드 등)이 남지 않게 비운다.
        detailNavKey.currentState?.popUntil((r) => r.isFirst);
        await idle(3500);
        await shot('p3_people_find');
        const demo = bool.fromEnvironment('SHOT_DEMO');
        final staff = find.textContaining(demo ? _demoPeople[_demoKey()]![0].$1 : 'Chatlish Team');
        if (await waitFor(staff, seconds: 12)) {
          await tester.tap(staff.first, warnIfMissed: false);
          await idle(1500);
          await shot('p4_person_sheet');
          final hello = find.text(tr('인사하기', 'Say hello', ja: 'あいさつする', zh: '打招呼', tw: '打招呼'));
          if (await waitFor(hello, seconds: 6)) {
            await tester.tap(hello.last, warnIfMissed: false);
            await idle(3000);
            await shot('p5_matched');
            final start = find.text(tr('대화 시작', 'Start chatting', ja: 'チャットを始める', zh: '开始聊天', tw: '開始聊天'));
            if (await waitFor(start, seconds: 8)) {
              await tester.tap(start.last, warnIfMissed: false);
              await idle(4000);
              note('after start: matches=${people.matches.length} fields=${find.byType(TextField).evaluate().length}');
              await shot('p6_people_chat');
              final field = find.byType(TextField);
              if (!demo && field.evaluate().isNotEmpty) {
                await tester.enterText(field.last, 'Hello! Nice to meet you.');
                await idle(600);
                final send = find.byIcon(Icons.send_rounded);
                if (send.evaluate().isNotEmpty) await tester.tap(send.last, warnIfMissed: false);
                await idle(3500);
                await shot('p7_people_chat_sent');
              }
              // 도구 줄(2026-12-20): ✦ AI 추천 → 문장 고르기, 교정 → 상대 문장 고쳐 보내기
              final ai = find.byKey(const ValueKey('tool_ai'));
              if (ai.evaluate().isNotEmpty) {
                await tester.tap(ai.first, warnIfMissed: false);
                final rung = find.byKey(const ValueKey('ai_rung_A2'));
                final okAi = await waitFor(rung, seconds: 50);
                await idle(600);
                await shot('pa_ai_help');
                note('ai rungs=$okAi');
                if (okAi) {
                  await tester.tap(rung.first, warnIfMissed: false);
                } else {
                  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
                }
                await idle(900);
                await shot('pb_ai_picked');
                final f2 = find.byType(TextField);
                if (f2.evaluate().isNotEmpty) tester.widget<TextField>(f2.last).controller?.clear();
                await idle(400);
              } else {
                note('tool_ai not found');
              }
              final trb = find.byKey(const ValueKey('tool_tr'));
              if (demo && trb.evaluate().isNotEmpty) {
                await tester.tap(trb.first, warnIfMissed: false);
                await idle(6000);
                await shot('pt_translate');
              }
              final fx = find.byKey(const ValueKey('tool_fix'));
              if (!demo && fx.evaluate().isNotEmpty) {
                await tester.tap(fx.first, warnIfMissed: false);
                await idle(1200);
                final fi = find.byKey(const ValueKey('fix_input'));
                if (fi.evaluate().isNotEmpty) {
                  tester.widget<TextField>(fi.first).controller?.text = 'Welcome to Chatlish! This room is for testing.';
                  await idle(500);
                  await shot('pc_fix_sheet');
                  await tester.tap(find.byKey(const ValueKey('fix_send')).first, warnIfMissed: false);
                  await idle(3500);
                  await shot('pd_fix_sent');
                } else {
                  note('fix sheet not open');
                }
              }
              final more = find.byIcon(Icons.more_vert_rounded);
              if (more.evaluate().isNotEmpty) {
                await tester.tap(more.last, warnIfMissed: false);
                await idle(900);
                await shot('p8_chat_menu');
                final rep = find.text(tr('신고', 'Report', ja: '通報', zh: '举报', tw: '檢舉'));
                if (rep.evaluate().isNotEmpty) {
                  await tester.tap(rep.last, warnIfMissed: false);
                  await idle(1200);
                  await shot('p9_report_sheet');
                  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
                  await idle(700);
                } else {
                  tester.state<NavigatorState>(find.byType(Navigator).first).pop();
                  await idle(500);
                }
              }
              // 사람 방은 맨 위 내비게이터에 열린다 — 넓은 화면에서도 닫아야 다음 탭을 누를 수 있다.
              final rootNav = tester.state<NavigatorState>(find.byType(Navigator).first);
              if (rootNav.canPop()) {
                rootNav.pop();
                await idle(900);
              }
            } else {
              note('start chatting not found');
            }
          } else {
            note('say hello not found');
          }
        } else {
          note('staff profile not in list');
        }
      }
    }

    // 9 프로필 탭 → 8 구독 시트
    await tap(find.byIcon(Icons.person_outline_rounded), last: true);
    await idle(1200);
    await shot('09_profile');
    // 포인트·다시 해 보기(2026-12-20, SHOT_POINTS): 실서버로 리포트 한 장을 만들어 넣고 → 리포트의 "다시 해 보기" → 문장마다 가리고 쓰기 → 완료(적립) → 포인트 화면
    if (const bool.fromEnvironment('SHOT_POINTS')) {
      final lang = appState.targetLang;
      const mine = [
        'I go to Busan last weekend with my friend.', 'We eated a lot of seafood there.', 'The weather was very good and I am happy.',
        'I want to going there again next month.', 'My friend said she like the beach more than mountain.', 'We was tired but it was fun trip.',
        'I am interesting in travel these days.', 'Do you have ever been to Korea?', 'I think Busan is more better than Seoul for vacation.',
        'Next time I will bring my camera for take pictures.',
      ];
      Map<String, dynamic>? result;
      try {
        final st = await ChatlishApi.post('/report', {
          'targetLang': lang, 'nativeLang': appState.nativeLang, 'level': appState.level, 'pro': false, 'tz': DateTime.now().timeZoneOffset.inMinutes,
          'turns': [for (final m in mine) ...[{'mine': false, 'text': 'Oh really? Tell me more.'}, {'mine': true, 'text': m}]],
        });
        note('points: report id=${st['id']}');
        for (var i = 0; i < 60 && result == null; i++) {
          await idle(4000);
          final g = await ChatlishApi.post('/report/get', {'id': st['id']});
          if (g['status'] == 'done') result = (g['result'] as Map).cast<String, dynamic>();
          if (g['status'] == 'error') break;
        }
      } catch (e) {
        note('points: report failed $e');
      }
      note('points: corrections=${(result?['corrections'] as List?)?.length}');
      if (result != null) {
        await reportService.debugSave(lang, result);
        await idle(800);
        final rep = find.byIcon(Icons.bar_chart_rounded);
        for (var i = 0; i < 8 && rep.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -300), warnIfMissed: false);
          await idle(400);
        }
        await tester.ensureVisible(rep.first);
        await idle(300);
        await tester.tap(rep.first, warnIfMissed: false);
        await idle(2500);
        final redo = find.byKey(const ValueKey('report_redo'));
        for (var i = 0; i < 8 && redo.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -300), warnIfMissed: false);
          await idle(400);
        }
        if (redo.evaluate().isNotEmpty) {
          await tester.ensureVisible(redo.first);
          await idle(400);
          await shot('r1_report_redo');
          await tester.tap(redo.first, warnIfMissed: false);
          await idle(1200);
          await shot('r2_redo_study');
          final items = PointsService.redoItems(reportService.saved(lang)!);
          for (var i = 0; i < items.length; i++) {
            await tester.tap(find.byKey(const ValueKey('redo_hide')), warnIfMissed: false);
            await idle(500);
            if (i == 0) {
              await tester.enterText(find.byKey(const ValueKey('redo_input')), 'I do not remember');
              await idle(300);
              await tester.tap(find.byKey(const ValueKey('redo_check')), warnIfMissed: false);
              await idle(600);
              await shot('r3_redo_wrong');
            }
            // 틀린 뒤 다시 넣을 때 시뮬레이터 입력기가 옛 글을 되돌려 놓아서, 글은 컨트롤러에 직접 넣는다.
            tester.widget<TextField>(find.byKey(const ValueKey('redo_input'))).controller!.text = items[i].better.toLowerCase();
            await idle(300);
            await tester.tap(find.byKey(const ValueKey('redo_check')), warnIfMissed: false);
            await idle(600);
            if (i == 0) await shot('r4_redo_right');
            await tester.ensureVisible(find.byKey(const ValueKey('redo_next')));
            await tester.tap(find.byKey(const ValueKey('redo_next')), warnIfMissed: false);
            await idle(i == items.length - 1 ? 3000 : 600);
          }
          await shot('r5_redo_done');
          note('points: balance=${points.balance} today=${points.today}');
          await tester.tap(find.byKey(const ValueKey('redo_close')), warnIfMissed: false);
          await idle(1000);
          await shot('r6_report_after');
        } else {
          note('points: redo card not found');
        }
        if (!wide) {
          if (back.evaluate().isNotEmpty) {
            await tester.tap(back.last, warnIfMissed: false);
          } else {
            tester.state<NavigatorState>(find.byType(Navigator).first).pop();
          }
          await idle(1200);
        }
        final row = find.text(PT.points());
        for (var i = 0; i < 4 && row.evaluate().isEmpty; i++) {
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 300), warnIfMissed: false);
          await idle(400);
        }
        if (row.evaluate().isNotEmpty) {
          await tester.ensureVisible(row.first);
          await idle(300);
          await tap(row);
          await idle(1500);
          await shot('r7_points');
          if (!wide) await tester.pageBack();
          await idle(700);
        } else {
          note('points: profile row not found');
        }
      }
    }
    // 알림 설정 화면(2026-12-19)
    if (const bool.fromEnvironment('SHOT_NOTI')) {
      final noti = find.text(tr('알림', 'Notifications', ja: '通知', zh: '通知', tw: '通知'));
      for (var i = 0; i < 6 && noti.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -300), warnIfMissed: false);
        await idle(400);
      }
      if (noti.evaluate().isNotEmpty) {
        await tester.ensureVisible(noti.first);
        await idle(300);
        await tap(noti);
        await idle(900);
        await shot('n1_notifications');
        final nb = find.byIcon(Icons.arrow_back);
        if (!wide) await tester.pageBack();
        await idle(700);
        if (nb.evaluate().isNotEmpty) note('noti back left');
      }
    }
    final up = find.text(tr('구독하기', 'Upgrade', ja: 'アップグレード', zh: '升级', tw: '升級'));
    // 짧은 화면(접는 폰 바깥 화면)에서는 구독 카드가 아래에 있어 아직 그려지지 않았을 수 있다 — 내려 가며 찾는다.
    for (var i = 0; i < 6 && up.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300), warnIfMissed: false);
      await idle(400);
    }
    if (await waitFor(up, seconds: 5)) {
      await tester.ensureVisible(up.first);
      await idle(300);
      await tester.tap(up.first, warnIfMissed: false);
      await idle(3500);
      await shot('08_subscription');
    } else {
      note('Upgrade not found');
    }
    await shot('zz_done');
    await idle(500);
  }, timeout: Timeout.none);
}
