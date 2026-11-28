import '../../services/people_service.dart';
import '../people/profile_edit_screen.dart';
import '../people/safety_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/account_service.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'report_screen.dart';
import '../flashcards/flashcard_screen.dart';
import '../../services/flashcard_service.dart';
import '../../services/memory_service.dart';
import '../../services/photo_verify_service.dart';
import '../verify/photo_verify_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: Listenable.merge([appState, progress, account]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                Text(appState.displayName, style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 6),
            _meCard(context),
            const SizedBox(height: 16),
            _scoreCard(context),
            const SizedBox(height: 24),

            _sectionHeader('학습 설정'),
            _langRow(context, '모국어', appState.nativeLang),
            _divider(),
            _langRow(context, '학습 언어', appState.targetLang, level: appState.level),
            _divider(),
            _prefRow(context, '학습 목표', appState.goals.isEmpty ? '미설정' : appState.goals.take(2).join(' · ')),
            _divider(),
            _toggleRow('번역 빠르게 (끄면 정확한 번역 · 무료는 하루 한도 있음)', appState.translateFast, appState.setTranslateFast),
            const SizedBox(height: 26),

            _sectionHeader('구독'),
            _upgradeCard(context),
            const SizedBox(height: 4),
            _lockedRow(context, 'AI 추천 문장 B1·B2', '전 레벨 잠금 해제', unlockAt: Tier.pro),
            _divider(),
            _lockedRow(context, '대화 리포트', '무제한 · 약점 전체', unlockAt: Tier.pro),
            const SizedBox(height: 26),

            if (account.peopleEnabled) ...[
            _sectionHeader('안전'),
            _safetyRow(context),
            const SizedBox(height: 26),

            _menuRow(context, Icons.people_alt_outlined, '언어 친구 프로필',
                people.hasProfile ? '사람에게 보이는 내 프로필 · 사진 · 위치 설정' : '사람과 언어를 교환하려면 프로필을 만들어요',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ProfileEditScreen())).then((_) => setState(() {}))),
            _divider(),
            _menuRow(context, Icons.shield_outlined, '안전 센터', '이용 규칙 · 차단 목록 · 신고 내역',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SafetyScreen()))),
            _divider(),
            _menuRow(context, Icons.verified_user_outlined, '사진인증',
                photoVerify.verified
                    ? '인증됨 · 프로필 사진을 바꾸면 다시 인증해요'
                    : photoVerify.inReview
                        ? '검토 중'
                        : '프로필 사진이 본인인지 셀카로 확인 · 언어 교환에 필요해요',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const PhotoVerifyScreen())).then((_) => setState(() {}))),
            _divider(),
            ],
            _menuRow(context, Icons.bar_chart_rounded, '학습 리포트', '내 대화 분석 · 교정 · 약점 · 다음 연습',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ReportScreen()))),
            _divider(),
            _menuRow(context, Icons.style_rounded, '플래시카드', '대화에서 뽑힌 표현 복습 · 오늘 ${flashcards.due.length}장',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const FlashcardScreen())).then((_) => setState(() {}))),
            _divider(),
            _menuRow(context, Icons.psychology_alt_outlined, 'AI 친구의 기억',
                chatMemory.isEmpty ? '아직 기억한 내용이 없어요 · 이 폰에만 저장돼요' : '나에 대해 ${chatMemory.count}가지를 기억해요 · 이 폰에만 저장돼요',
                onTap: _showMemory),
            const SizedBox(height: 26),

            _sectionHeader('약관 · 계정'),
            _menuRow(context, Icons.description_outlined, '이용약관', 'AI 기능 안내 · 구독 · 이용 규칙',
                onTap: () => _open('terms')),
            _divider(),
            _menuRow(context, Icons.lock_outline_rounded, '개인정보처리방침', '무엇을 처리하고 어디에 저장하는지',
                onTap: () => _open('privacy')),
            _divider(),
            if (account.peopleEnabled) ...[
            _menuRow(context, Icons.groups_outlined, '커뮤니티 가이드', '언어 교환에서 지킬 것 · 나를 지키는 방법',
                onTap: () => _open('guidelines')),
            _divider(),
            ],
            _menuRow(context, Icons.child_care_outlined, '아동 안전 기준', '미성년자 보호 원칙 · 신고 방법',
                onTap: () => _open('safety')),
            _divider(),
            _menuRow(context, Icons.delete_outline_rounded, '계정 삭제', '서버와 이 폰의 내 자료를 모두 지워요 · 되돌릴 수 없어요',
                onTap: _deleteAccount),
            const SizedBox(height: 18),
            Center(
              child: Text(
                  'AI 코치와 AI 친구는 사람이 아니며 답이 틀릴 수 있어요.\n'
                  '${account.id == null ? '' : '계정 번호 ${account.id} · '}Chatlish',
                  textAlign: TextAlign.center,
                  style: AppType.micro.copyWith(color: AppColors.inkFaint, height: 1.6)),
            ),
          ],
        ),
      ),
    );
  }

  // ---- header card ----
  Widget _meCard(BuildContext context) {
    return Tappable(
      scale: 0.99,
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 74,
                height: 74,
                alignment: Alignment.center,
                decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: AppColors.brandSunset)),
                child: Text(appState.displayName.isEmpty ? '?' : appState.displayName.characters.first.toUpperCase(),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: AppColors.bg, shape: BoxShape.circle),
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(gradient: LinearGradient(colors: AppColors.brandSunset), shape: BoxShape.circle),
                    child: const Icon(Icons.edit_rounded, color: Colors.white, size: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(appState.displayName, style: AppType.serif(20)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    LangFlag(lang: appState.nativeLang, size: 20),
                    const SizedBox(width: 6),
                    Icon(Icons.arrow_right_alt_rounded, size: 16, color: AppColors.inkFaint),
                    const SizedBox(width: 6),
                    LangFlag(lang: appState.targetLang, size: 20),
                    const SizedBox(width: 8),
                    Tag(text: appState.level, color: AppColors.teal),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }

  /// "학습→사용→점수→동기" 닫힌 루프(메모 01)의 점수 표면 — 프로필 상단 상시 노출.
  Widget _scoreCard(BuildContext context) {
    return Tappable(
      scale: 0.99,
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const ReportScreen())),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
          boxShadow: AppColors.softShadow,
        ),
        child: Row(
          children: [
            _scoreStat('학습 점수', '${progress.learnPoints}', AppColors.teal),
            _scoreDivider(),
            _scoreStat('실전 점수', '${progress.usePoints}', AppColors.coral),
            _scoreDivider(),
            _scoreStat('연속 학습', '${progress.streakDays}일', AppColors.indigo),
            const SizedBox(width: 6),
            Tag(text: progress.tier.label, color: AppColors.purple),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _scoreStat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: AppType.serif(18, color: color)),
          const SizedBox(height: 2),
          Text(label, style: AppType.micro),
        ],
      ),
    );
  }

  Widget _scoreDivider() => Container(width: 1, height: 28, color: AppColors.lineSoft);

  // ---- building blocks ----
  Widget _sectionHeader(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Eyebrow(t),
      );

  Widget _divider() => Divider(height: 1, color: AppColors.lineSoft);

  Widget _prefRow(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
    bool dealbreaker = false,
    String? trailingBadge,
  }) {
    return Tappable(
      scale: 0.995,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            if (dealbreaker)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text('필수', style: AppType.micro.copyWith(color: AppColors.purple)),
              ),
            if (trailingBadge != null) ...[
              Tag(text: trailingBadge, color: AppColors.teal),
              const SizedBox(width: 8),
            ],
            Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: valueColor ?? AppColors.inkFaint)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _langRow(BuildContext context, String label, String lang, {String? level}) {
    return Tappable(
      scale: 0.995,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            Text(Language.byCode(lang).native, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.inkSoft)),
            const SizedBox(width: 8),
            LangFlag(lang: lang, size: 22),
            if (level != null) ...[
              const SizedBox(width: 8),
              Tag(text: level, color: AppColors.teal),
            ],
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _toggleRow(String title, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
          Switch(value: value, activeThumbColor: AppColors.ink, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _upgradeCard(BuildContext context) {
    final t = progress.tier;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.purpleSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Tappable(
            onTap: () => showUpgradeSheet(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(30)),
              child: Text(t == Tier.free ? 'Upgrade' : t.label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.purple)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
                t == Tier.free
                    ? 'chatlish+ 로 AI 추천 문장 전 단계와 리포트 무제한을 열어요'
                    : '현재 ${t.label} 플랜 — ${t.price}/월 · 플랜 변경은 여기서',
                style: const TextStyle(fontSize: 12.5, height: 1.4, fontWeight: FontWeight.w500, color: AppColors.ink)),
          ),
        ],
      ),
    );
  }

  Widget _lockedRow(BuildContext context, String label, String value, {Tier? unlockAt}) {
    final unlocked = unlockAt != null && progress.tier.atLeast(unlockAt);
    return Tappable(
      scale: 0.995,
      onTap: unlocked ? null : () => showUpgradeSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink))),
            Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.inkFaint)),
            const SizedBox(width: 8),
            Icon(unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                color: unlocked ? AppColors.teal : AppColors.inkFaint, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _safetyRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const Icon(Icons.shield_outlined, color: AppColors.ink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('커뮤니티 안전', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text('대화 첫 3일 연락처 가림 · 신고 · 차단 · 무관용 정책',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
        ],
      ),
    );
  }

  Future<void> _open(String page) async {
    final ok = await launchUrl(Uri.parse('https://talkverse.uk/chatlish/$page/'), mode: LaunchMode.externalApplication)
        .catchError((_) => false);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating, content: Text('talkverse.uk/chatlish/$page 를 브라우저에서 열어 주세요')));
    }
  }

  Future<void> _deleteAccount() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('계정을 삭제할까요?'),
        content: const Text('삭제되는 것\n'
            '• 서버: 계정과 사용 기록\n'
            '• 이 폰: AI 대화 기록과 기억, 복습 카드, 학습 리포트, 설정\n\n'
            '되돌릴 수 없어요. 구독 중이라면 스토어에서 따로 해지해야 해요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('삭제', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    showDialog<void>(
        context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
    var ok = true;
    try {
      await account.deleteAccount();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating, content: Text('삭제하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요.')));
      return;
    }
    Navigator.of(context, rootNavigator: true)
        .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const _DeletedScreen()), (_) => false);
  }

  /// AI 친구가 기억하는 내용 보기 + 전부 지우기(대화 이력 포함).
  Future<void> _showMemory() async {
    final wipe = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('AI 친구의 기억'),
        content: SingleChildScrollView(
          child: Text(chatMemory.isEmpty
              ? '아직 기억한 내용이 없어요.\n대화를 나누고 방을 나가면 AI 친구가 나에 대해 알게 된 것을 짧게 적어 둬요.'
              : [
                  if (chatMemory.key.isNotEmpty || chatMemory.events.isNotEmpty) '★ 항상 기억하는 것',
                  for (final s in ChatMemory.slots)
                    if (chatMemory.key[s.$1] != null) '• ${s.$2}: ${chatMemory.key[s.$1]}',
                  for (final e in chatMemory.events) '• 큰 일: $e',
                  if (chatMemory.facts.isNotEmpty) '\n그 밖에',
                  for (final f in chatMemory.facts) '• $f',
                  '\n이 메모와 대화 기록은 이 폰에만 저장돼요.',
                ].join('\n')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('기억·대화 기록 지우기')),
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('닫기')),
        ],
      ),
    );
    if (wipe != true) return;
    await chatMemory.clearAll();
    if (mounted) setState(() {});
  }

  Widget _menuRow(BuildContext context, IconData icon, String title, String sub, {VoidCallback? onTap}) {
    return Tappable(
      scale: 0.995,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.ink, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(sub, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.inkFaint),
          ],
        ),
      ),
    );
  }
}


/// 계정 삭제 뒤의 마지막 화면. 메모리에 남은 상태가 다시 저장되지 않도록 앱을 닫게 한다.
class _DeletedScreen extends StatelessWidget {
  const _DeletedScreen();

  @override
  Widget build(BuildContext context) {
    final android = Theme.of(context).platform == TargetPlatform.android;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline_rounded, size: 54, color: AppColors.teal),
                const SizedBox(height: 18),
                Text('계정이 삭제됐어요', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 10),
                Text(
                    android
                        ? '서버와 이 폰의 자료를 모두 지웠어요.\n다시 쓰려면 앱을 새로 열어 주세요.'
                        : '서버와 이 폰의 자료를 모두 지웠어요.\n앱을 완전히 닫았다가 다시 열면 처음부터 시작해요.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
                if (android) ...[
                  const SizedBox(height: 26),
                  GradientButton(label: '앱 닫기', onTap: () => SystemNavigator.pop()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
