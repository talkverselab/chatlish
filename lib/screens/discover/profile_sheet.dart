import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../l10n/tr.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';

void showProfileSheet(BuildContext context, MatchProfile p) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ProfileSheet(profile: p),
  );
}

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet({required this.profile});
  final MatchProfile profile;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.bg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              ListView(
                controller: scroll,
                padding: EdgeInsets.zero,
                children: [
                  _hero(context),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _nameRow(context),
                        const SizedBox(height: 14),
                        _langCard(context),
                        const SizedBox(height: 14),
                        _section(context, tr('소개', 'About', ja: '自己紹介', zh: '简介', tw: '簡介')),
                        Text(profile.bio, style: Theme.of(context).textTheme.bodyLarge),
                        const SizedBox(height: 18),
                        for (final card in profile.prompts) ...[
                          _promptCard(context, card),
                          const SizedBox(height: 12),
                        ],
                        _photo(profile.photos.length > 1 ? profile.photos[1] : profile.photos[0]),
                        const SizedBox(height: 18),
                        _section(context, tr('관심사', 'Interests', ja: '興味', zh: '兴趣', tw: '興趣')),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [for (final i in profile.interests) Tag(text: i, color: AppColors.indigo)],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(top: 12, right: 16, child: _closeBtn(context)),
              Positioned(left: 0, right: 0, bottom: 0, child: _actionBar(context)),
            ],
          ),
        );
      },
    );
  }

  Widget _hero(BuildContext context) => SizedBox(
        height: 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SmartImage(url: profile.photos.first, seed: profile.name),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x880A0B0F)],
                ),
              ),
            ),
            if (profile.online)
              Positioned(
                left: 18,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0x55000000),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(tr('● 지금 온라인', '● Online now', ja: '● 現在オンライン', zh: '● 当前在线', tw: '● 目前線上'),
                      style: const TextStyle(color: AppColors.online, fontSize: 11, fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
      );

  Widget _nameRow(BuildContext context) => Row(
        children: [
          Text('${profile.name}, ${profile.age}', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(width: 7),
          if (profile.verified) const Icon(Icons.verified_rounded, color: Color(0xFF35A7FF), size: 20),
          if (profile.botId != null) const Tag(text: 'AI', color: AppColors.teal, filled: true),
          const Spacer(),
          Text('${profile.city}, ${profile.country}', style: Theme.of(context).textTheme.bodySmall),
        ],
      );

  Widget _langCard(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            LabeledFlag(label: tr('모국어', 'Native', ja: '母語', zh: '母语', tw: '母語'), lang: profile.nativeLang),
            _divider(),
            LabeledFlag(label: tr('유창', 'Fluent', ja: '流暢', zh: '流利', tw: '流利'), lang: profile.fluent.length > 1 ? profile.fluent[1] : profile.fluent.first),
            _divider(),
            Column(
              children: [
                Text(tr('학습 · ${profile.level}', 'Learning · ${profile.level}',
                    ja: '学習 · ${profile.level}',
                    zh: '学习 · ${profile.level}',
                    tw: '學習 · ${profile.level}', /*L10N*/ x: {'ar': 'يتعلّم · ${profile.level}', 'de': 'Lernt · ${profile.level}', 'el': 'Μαθαίνει · ${profile.level}', 'es': 'Aprendiendo · ${profile.level}', 'fa': 'در حال یادگیری · ${profile.level}', 'fil': 'Inaaral · ${profile.level}', 'fr': 'Apprend · ${profile.level}', 'hi': 'सीख रहे हैं · ${profile.level}', 'hu': 'Tanul · ${profile.level}', 'id': 'Belajar · ${profile.level}', 'it': 'Studia · ${profile.level}', 'kk': 'Үйренуде · ${profile.level}', 'km': 'កំពុងរៀន · ${profile.level}', 'lo': 'ກຳລັງຮຽນ · ${profile.level}', 'mn': 'Сурч байна · ${profile.level}', 'ms': 'Belajar · ${profile.level}', 'my': 'သင်ယူနေ · ${profile.level}', 'nl': 'Niveau · ${profile.level}', 'pl': 'Uczy się · ${profile.level}', 'pt': 'Aprendendo · ${profile.level}', 'ru': 'Учит · ${profile.level}', 'th': 'กำลังเรียน · ${profile.level}', 'tr': 'Öğreniyor · ${profile.level}', 'uz': 'Oʻrganmoqda · ${profile.level}', 'vi': 'Đang học · ${profile.level}'} /*END*/), style: AppType.micro.copyWith(color: AppColors.coral)),
                const SizedBox(height: 6),
                LangFlag(lang: profile.learning.first, size: 26),
              ],
            ),
          ],
        ),
      );

  Widget _divider() => Container(width: 1, height: 36, color: AppColors.line);

  Widget _section(BuildContext context, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Eyebrow(t),
      );

  Widget _promptCard(BuildContext context, PromptCard card) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.line),
          boxShadow: AppColors.softShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.question, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(card.answer,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17, height: 1.3)),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Tappable(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.coralSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.favorite_rounded, color: AppColors.coral, size: 18),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _photo(String url) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(aspectRatio: 4 / 5, child: SmartImage(url: url, seed: '${profile.name}b')),
      );

  Widget _closeBtn(BuildContext context) => Tappable(
        onTap: () => Navigator.pop(context),
        child: Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.close_rounded, size: 20, color: AppColors.ink),
        ),
      );

  Widget _actionBar(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            _round(Icons.close_rounded, AppColors.inkSoft, () => Navigator.pop(context)),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: tr('인사 보내기', 'Say hi', ja: 'あいさつする', zh: '打个招呼', tw: '打個招呼'),
                icon: Icons.waving_hand_rounded,
                height: 52,
                onTap: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 12),
            _round(Icons.star_rounded, AppColors.indigo, () => Navigator.pop(context)),
          ],
        ),
      );

  Widget _round(IconData icon, Color color, VoidCallback onTap) => Tappable(
        onTap: onTap,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line, width: 1.4),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      );
}
