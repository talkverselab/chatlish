import 'package:flutter/material.dart';

import '../../l10n/find_strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// 나이대·성별 고르기(2026-12-13, 선택 입력). 폰에만 저장하고, 서버에는 계정 번호 없는 묶음별 합계에만 더해진다.
const segAges = ['10', '20', '30', '40', '50'];
String segAgeLabel(String a) => switch (a) {
      '10' => fs('t10'),
      '20' => fs('a20'),
      '30' => fs('a30'),
      '40' => fs('t40'),
      '50' => fs('t50'),
      _ => '',
    };
String segSummary() {
  final parts = [
    segAgeLabel(appState.myAge),
    if (appState.mySex == 'F') fs('female') else if (appState.mySex == 'M') fs('male'),
  ].where((s) => s.isNotEmpty);
  return parts.isEmpty ? fs('not_set') : parts.join(' · ');
}

/// 온보딩·시트가 같이 쓰는 고르기 칸. 누르는 즉시 저장한다(다시 누르면 지움).
class SegPicker extends StatelessWidget {
  const SegPicker({super.key});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in segAges)
                PillChip(
                  key: Key('seg_age_$a'),
                  label: segAgeLabel(a),
                  selected: appState.myAge == a,
                  dense: true,
                  onTap: () => appState.setSeg(appState.myAge == a ? '' : a, appState.mySex),
                ),
            ]),
            const SizedBox(height: 14),
            Text(fs('sex_q'), style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (k, l) in [('F', fs('female')), ('M', fs('male')), ('', fs('no_say'))])
                PillChip(
                  key: Key('seg_sex_$k'),
                  label: l,
                  selected: appState.mySex == k && (k.isNotEmpty || appState.segAsked),
                  dense: true,
                  accent: AppColors.teal,
                  onTap: () => appState.setSeg(appState.myAge, k),
                ),
            ]),
          ],
        ),
      );
}

Future<void> showSegSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(22, 20, 22, 20 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(fs('age_q_title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 6),
            Text(fs('age_q_sub'), style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.inkSoft)),
            const SizedBox(height: 16),
            const SegPicker(),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('seg_save'),
                style: FilledButton.styleFrom(backgroundColor: AppColors.coral, padding: const EdgeInsets.symmetric(vertical: 14)),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(fs('save'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
