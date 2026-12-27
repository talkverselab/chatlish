import 'package:flutter/material.dart';
import '../../widgets/two_pane.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import 'onboarding_flow.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 온보딩에서 모국어를 바꾸고 돌아오면 글자 언어가 따라 바뀌게.
    return ListenableBuilder(listenable: appState, builder: (context, _) => _body(context));
  }

  static const _paper = Color(0xFFFEFBF4);

  Widget _body(BuildContext context) {
    return Scaffold(
      backgroundColor: _paper,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 인사말로 만든 세계 지도(2026-12-20 사용자 "사람이 없는 방향인데 밝게... 여러나라 언어가 보이게" · "hinge의 톤" —
          // 종이색 바탕·세리프). 2026-12-21 사용자 "c3가 좋지 않나?" → 틸·코랄 글자로 촘촘히 채운 C3 느낌. 실제 인사말만 넣어
          // tools/cover/build.py 로 그린다(Grok 그림에는 없는 낱말이 섞여 있었다). 바탕색은 그림과 같은 _paper.
          SafeArea(
            child: Align(
              alignment: const Alignment(0, -0.42),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Image.asset('assets/images/welcome_hero.jpg', fit: BoxFit.fitWidth),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              // 태블릿·가로 화면: 그림은 화면 가득, 글과 단추는 왼쪽 520 안에.
              child: Align(
                // 넓은 화면에서는 가운데에 둔다(2026-12-13 — 왼쪽에 몰려 오른쪽 절반이 비어 보였다). 폰에서는 화면 너비를 다 쓰므로 그대로다.
                alignment: Alignment.center,
                child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(size: 30),
                  const Spacer(),
                  const Eyebrow('LANGUAGE EXCHANGE'),
                  const SizedBox(height: 14),
                  Text(
                    tr('외국인 친구와\n언어를 교환하세요.', 'Language exchange\nwith real people.',
                        ja: '世界の友達と\n言語交換しよう。',
                        zh: '和外国朋友\n交换语言。',
                        tw: '和外國朋友\n交換語言。'),
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 30,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tr('내 언어를 가르쳐 주고, 배우는 언어로 대화해요. 서로 문장을 고쳐 주고, 막히면 AI가 도와줘요.',
                        'Teach your language, practice theirs. Correct each other, and let AI help when you get stuck.',
                        ja: '自分の言語を教え、学びたい言語で話そう。お互いに文を直し合い、詰まったらAIが助けます。',
                        zh: '教对方你的语言，用你在学的语言聊天。互相纠正句子，卡住时 AI 来帮忙。',
                        tw: '教對方你的語言，用你在學的語言聊天。互相糾正句子，卡住時 AI 來幫忙。'),
                    style: TextStyle(
                      color: AppColors.inkSoft,
                      fontSize: 14.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 30),
                  GradientButton(
                    label: tr('시작하기', 'Get started', ja: 'はじめる', zh: '开始', tw: '開始'),
                    icon: Icons.arrow_forward_rounded,
                    // HeroSplit 은 너비·방향과 상관없이 같은 모양이고, 온보딩에는 열쇠를 줘서
                    // 접고 펴거나 돌려도 단계와 입력이 남는다(열쇠는 열 때마다 새로 — 겹치지 않게).
                    onTap: () {
                      final flowKey = GlobalKey();
                      Navigator.of(context).push(_fade(HeroSplit(child: OnboardingFlow(key: flowKey))));
                    },
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: GestureDetector(
                      onTap: () => launchUrl(Uri.parse('https://talkverse.uk/chatlish/terms/'),
                          mode: LaunchMode.externalApplication),
                      child: Text(
                        tr('시작하면 이용약관·개인정보처리방침에 동의하고 만 14세 이상임을 확인하는 것으로 봅니다.\n언어 교환(사람과 대화)은 만 18세 이상만 쓸 수 있어요. 약관 보기 ›',
                            'By starting, you agree to the Terms and Privacy Policy and confirm you are 14 or older.\nLanguage exchange with other people is for ages 18 and up. View terms ›',
                            ja: '始めると、利用規約・プライバシーポリシーに同意し、14歳以上であることを確認したものとみなされます。\n言語交換（人との会話）は18歳以上の方のみご利用いただけます。規約を見る ›',
                            zh: '开始即表示你同意服务条款和隐私政策，并确认已年满 14 岁。\n语言交换（与真人对话）仅限年满 18 岁的用户。查看条款 ›',
                            tw: '開始即表示你同意服務條款和隱私權政策，並確認已年滿 14 歲。\n語言交換（與真人對話）僅限年滿 18 歲的使用者。查看條款 ›'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.inkFaint, fontSize: 11.5, height: 1.5, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Route _fade(Widget page) => PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, a, __) => page,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      );
}
