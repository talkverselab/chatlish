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
          // 종이색 바탕·먹색 세리프·틸과 코랄은 포인트만. Grok 생성 그림, 바탕색은 그림과 같은 _paper).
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
                  const Eyebrow('MEET · TALK · LEARN'),
                  const SizedBox(height: 14),
                  Text(
                    tr('외국인 친구와 대화하세요.\n막히면 AI가 도와줘요.', 'Talk with real people.\nAI helps when you get stuck.',
                        ja: '世界の友達と話そう。\n詰まったらAIが助けます。',
                        zh: '和外国朋友聊天。\n卡住时 AI 来帮你。',
                        tw: '和外國朋友聊天。\n卡住時 AI 來幫你。'),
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
                    tr('언어 교환 친구, AI 친구, 코치와 함께 배우는 외국어 회화 앱.',
                        'Language exchange partners, AI friends and coaches in one conversation app.',
                        ja: '言語交換の友達、AIフレンド、コーチと学ぶ外国語会話アプリ。',
                        zh: '语言交换伙伴、AI 朋友和教练，一起练外语口语。',
                        tw: '語言交換夥伴、AI 朋友和教練，一起練外語會話。'),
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
                    onTap: () => Navigator.of(context).push(
                      _fade(const HeroSplit(child: OnboardingFlow())),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: GestureDetector(
                      onTap: () => launchUrl(Uri.parse('https://talkverse.uk/chatlish/terms/'),
                          mode: LaunchMode.externalApplication),
                      child: Text(
                        tr('시작하면 이용약관·개인정보처리방침에 동의하고\n만 14세 이상임을 확인하는 것으로 봅니다. 약관 보기 ›',
                            'By starting, you agree to the Terms and Privacy Policy\nand confirm you are 14 or older. View terms ›',
                            ja: '始めると、利用規約・プライバシーポリシーに同意し、\n14歳以上であることを確認したものとみなされます。規約を見る ›',
                            zh: '开始即表示你同意服务条款和隐私政策，\n并确认已年满 14 岁。查看条款 ›',
                            tw: '開始即表示你同意服務條款和隱私權政策，\n並確認已年滿 14 歲。查看條款 ›'),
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
