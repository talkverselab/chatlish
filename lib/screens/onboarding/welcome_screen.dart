import 'package:flutter/material.dart';
import '../../widgets/two_pane.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr.dart';
import '../../state/app_state.dart';
import '../../widgets/ui_kit.dart';
import 'onboarding_flow.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // 온보딩에서 모국어를 바꾸고 돌아오면 글자 언어가 따라 바뀌게.
    return ListenableBuilder(listenable: appState, builder: (context, _) => _body(context));
  }

  Widget _body(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // City-at-dusk hero.
          // 앱에 넣어 둔 그림(전에는 외부 주소에서 받았다 — 2026-12-08 번들로).
          Image.asset('assets/images/welcome_hero.jpg', fit: BoxFit.cover),
          // Legibility gradient.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x66101018),
                  Color(0xF20E0F14),
                ],
                stops: [0.0, 0.45, 0.9],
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
                  const BrandMark(size: 30, onDark: true),
                  const Spacer(),
                  const Eyebrow('TALK · LEARN · REVIEW'),
                  const SizedBox(height: 14),
                  Text(
                    tr('그냥 대화하세요.\n말하면서 늡니다.', 'Just talk.\nLearn as you go.',
                        ja: 'とにかく話そう。\n話すほど上達します。',
                        zh: '尽管聊吧。\n边说边进步。',
                        tw: '盡管聊吧。\n邊說邊進步。'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    tr('배우는 언어로만 말하는 AI 친구와 대화하며 배우는 외국어 회화 앱.',
                        'Chat with AI friends who only speak the language you\'re learning.',
                        ja: '学習中の言語だけで話すAIフレンドと会話して学ぶ、外国語会話アプリ。',
                        zh: '和只说你所学语言的 AI 朋友聊天，边聊边学的外语口语应用。',
                        tw: '和只說你所學語言的 AI 朋友聊天，邊聊邊學的外語會話 App。'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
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
                            color: Colors.white.withValues(alpha: 0.62), fontSize: 11.5, height: 1.5, fontWeight: FontWeight.w500),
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
