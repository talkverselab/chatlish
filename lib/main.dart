import 'widgets/two_pane.dart';
import 'services/reminder_service.dart';
import 'services/push_service.dart';
import 'services/points_service.dart';
import 'services/report_service.dart';
import 'screens/points/points_strings.dart';
import 'package:flutter/material.dart';
import 'l10n/tr.dart';
import 'package:flutter/services.dart';

import 'data/bot_repository.dart';
import 'data/ladder_repository.dart';
import 'data/testprep_repository.dart';
import 'services/account_service.dart';
import 'services/flashcard_service.dart';
import 'services/memory_service.dart';
import 'services/people_service.dart';
import 'services/photo_verify_service.dart';
import 'services/presence_service.dart';
import 'services/pron_service.dart';
import 'services/purchase_service.dart';
import 'state/app_state.dart';
import 'state/progress_state.dart';
import 'theme/app_theme.dart';
import 'screens/home/main_shell.dart';
import 'screens/onboarding/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android(갤럭시)
    statusBarBrightness: Brightness.light, // iOS(아이폰) — 밝은 배경 = 어두운 아이콘
  ));
  // Bundled content DBs + 영속 상태(온보딩·점수·티어) 복원.
  await Future.wait([
    LadderRepository.load(),
    TestPrepRepository.load(),
    appState.load(),
    progress.load(),
    flashcards.load(),
    BotRepository.load(),
    chatMemory.load(),
    account.init(),
    photoVerify.init(),
    pron.load(),
    reminder.load(),
    push.load(),
    points.load(),
  ]);
  // 30일 지난 대화 지우기 · 비고 7일 지난 방은 목록에서 빼기(2026-12-11)
  final goneRooms = await chatMemory.purgeOld();
  appState.dropMatchedBots([for (final k in goneRooms) if (k.startsWith('bot:')) k.substring(4)]);
  // 계정 만들기·등급 맞추기·지난 구매 확인은 화면을 막지 않고 뒤에서.
  account.refresh().then((_) {
    purchases.init();
    push.refresh(); // 알림을 허용한 폰이면 푸시 토큰을 다시 올린다
    points.refresh();
    if (account.peopleEnabled) people.init(); // 언어 친구(사람) 프로필·방 목록 — 서버에서 열려 있을 때만
  });
  // 리포트가 도착하면: 포인트를 새로 받고, 다시 해 볼 문장이 있으면 내일 한 번 알린다.
  reportService.onDone = (r) {
    points.refresh();
    final n = PointsService.redoItems(r).length;
    if (n > 0) reminder.scheduleRedo(title: PT.notiTitle(), body: PT.notiBody(n, points.ptsOf('redo')));
  };
  presence.start(); // 머문 시간(초)·연 횟수를 서버의 날짜별 합계로
  runApp(const TalkverseApp());
}

class TalkverseApp extends StatelessWidget {
  const TalkverseApp({super.key});

  // 첫 화면은 시작할 때 한 번만 정한다 — 온보딩을 끝내는 순간 아래에 깔린 첫 화면이 바뀌지 않게.
  static final bool _startOnboarded = appState.onboarded;

  @override
  Widget build(BuildContext context) {
    // 모국어(화면 글자 언어)가 바뀌면 앱 전체를 다시 그린다.
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: 'Chatlish',
        debugShowCheckedModeBanner: false,
        navigatorObservers: [RootPushObserver()],
        theme: AppTheme.light(),
        // 아랍어·페르시아어 화면은 오른쪽에서 왼쪽으로(2026-12-10).
        builder: (context, child) => Directionality(textDirection: uiRtl ? TextDirection.rtl : TextDirection.ltr, child: child ?? const SizedBox.shrink()),
        // 온보딩은 1회 — 이후 실행은 저장된 설정으로 메인 셸 직행.
        home: _startOnboarded ? const MainShell() : const WelcomeScreen(),
      ),
    );
  }
}
