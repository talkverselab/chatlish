import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';
import 'onboarding_flow.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161B),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // City-at-dusk hero.
          const SmartImage(url: 'https://picsum.photos/seed/tv_city_hero/1200/2200', seed: 'cityhero'),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(size: 30, onDark: true),
                  const Spacer(),
                  const Eyebrow('LEARN · SPEAK · REVIEW'),
                  const SizedBox(height: 14),
                  const Text(
                    '풀고, 말하고,\n바로 교정받는 외국어',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'AI 코치와 문제를 풀고 대화로 연습하는\n외국어 회화 학습 앱.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 14.5,
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 30),
                  GradientButton(
                    label: '시작하기',
                    icon: Icons.arrow_forward_rounded,
                    onTap: () => Navigator.of(context).push(
                      _fade(const OnboardingFlow()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: GestureDetector(
                      onTap: () => launchUrl(Uri.parse('https://talkverse.uk/chatlish/terms/'),
                          mode: LaunchMode.externalApplication),
                      child: Text(
                        '시작하면 이용약관·개인정보처리방침에 동의하고\n만 14세 이상임을 확인하는 것으로 봅니다. 약관 보기 ›',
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
