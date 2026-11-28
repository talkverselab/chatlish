import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';
import '../chat/chat_room.dart';
import 'travel_map.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  int _mode = 0; // 0 전체, 1 근처, 2 여행
  String _langFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _header(context),
          _modeRow(),
          if (_mode != 2) _langRow(),
          Expanded(child: _mode == 2 ? const TravelMap() : _feed(context)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 6),
      child: Row(
        children: [
          Text('Standouts', style: Theme.of(context).textTheme.headlineSmall),
          const Spacer(),
          _icon(Icons.search_rounded),
          _icon(Icons.tune_rounded),
        ],
      ),
    );
  }

  Widget _icon(IconData i) => IconButton(onPressed: () {}, icon: Icon(i, size: 22, color: AppColors.ink));

  Widget _modeRow() {
    const labels = ['전체', '근처', '여행'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _ModePill(
                label: labels[i],
                icon: i == 2 ? Icons.map_outlined : null,
                selected: _mode == i,
                onTap: () => setState(() => _mode = i),
              ),
            ),
        ],
      ),
    );
  }

  Widget _langRow() {
    final langs = [Language.byCode('en'), Language.byCode('ko'), Language.byCode('ja'), Language.byCode('tw')];
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          PillChip(label: '모든 언어', selected: _langFilter == 'all', dense: true, accent: AppColors.ink, onTap: () => setState(() => _langFilter = 'all')),
          const SizedBox(width: 8),
          for (final l in langs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PillChip(
                label: l.native,
                selected: _langFilter == l.code,
                dense: true,
                accent: AppColors.ink,
                leading: LangFlag(lang: l.code, size: 15, ring: false),
                onTap: () => setState(() => _langFilter = l.code),
              ),
            ),
        ],
      ),
    );
  }

  Widget _feed(BuildContext context) {
    final users = (_mode == 1 ? Mock.community.where((u) => u.online).toList() : Mock.community)
        .where((u) => _langFilter == 'all' || u.nativeLang == _langFilter || u.learningLang == _langFilter)
        .toList();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: users.length,
      itemBuilder: (context, i) => _StandoutCard(user: users[i]),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      scale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : Colors.transparent,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: selected ? AppColors.ink : AppColors.line, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? Colors.white : AppColors.inkSoft),
              const SizedBox(width: 5),
            ],
            Text(label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.inkSoft,
                  letterSpacing: -0.1,
                )),
          ],
        ),
      ),
    );
  }
}

/// Hinge "Standouts"-style editorial card.
class _StandoutCard extends StatelessWidget {
  const _StandoutCard({required this.user});
  final CommunityUser user;

  void _open(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatRoom(
        title: user.name,
        photoSeed: user.photoSeed,
        isPersona: false,
        partnerNative: user.nativeLang,
        myTarget: appState.targetLang,
        online: user.online,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.line),
          boxShadow: AppColors.softShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo with overlaid name.
            GestureDetector(
              onTap: () => _open(context),
              child: AspectRatio(
                aspectRatio: 5 / 4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SmartImage(url: Img.person(user.photoSeed, w: 900, h: 720), seed: user.photoSeed),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC0A0B0F)],
                          stops: [0.45, 1],
                        ),
                      ),
                    ),
                    if (user.online)
                      Positioned(
                        top: 14,
                        right: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: const Color(0x55000000), borderRadius: BorderRadius.circular(30)),
                          child: const Text('● 온라인', style: TextStyle(color: AppColors.online, fontSize: 10.5, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    Positioned(
                      left: 18,
                      bottom: 14,
                      child: Text(user.name, style: AppType.serif(26, color: Colors.white, weight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
            // Footer: status as an editorial line + langs + connect.
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.status,
                      style: const TextStyle(fontSize: 14.5, height: 1.4, fontWeight: FontWeight.w500, color: AppColors.ink)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _langChip(),
                      const Spacer(),
                      _connectButton(context),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _langChip() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LangFlag(lang: user.nativeLang, size: 18, ring: false),
          const SizedBox(width: 6),
          Icon(Icons.arrow_right_alt_rounded, size: 16, color: AppColors.inkFaint),
          const SizedBox(width: 6),
          LangFlag(lang: user.learningLang, size: 18, ring: false),
          if (user.extraLangs > 0) ...[
            const SizedBox(width: 6),
            Text('+${user.extraLangs}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkFaint)),
          ],
        ],
      ),
    );
  }

  Widget _connectButton(BuildContext context) {
    return Tappable(
      onTap: () => _open(context),
      scale: 0.9,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.brandSunset),
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: AppColors.coral.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: const Icon(Icons.waving_hand_rounded, color: Colors.white, size: 20),
      ),
    );
  }
}
