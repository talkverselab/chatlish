import 'package:flutter/material.dart';

import '../../l10n/multi_lang_strings.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/ui_kit.dart';

/// 배우는 언어 바꾸기·더하기·빼기(2026-12-12: 여러 언어를 함께 배울 수 있다).
/// 위쪽 = 배우는 언어(누르면 그 언어로, 수준 A1~B2 도 여기서), 아래쪽 = 더할 수 있는 언어.
Future<void> showLangSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (ctx, scroll) => ListenableBuilder(
          listenable: appState,
          builder: (ctx, _) {
            final mine = appState.targetLangs;
            final others = Language.all.where((l) => !mine.contains(l.code) && l.code != appState.nativeLang).toList();
            return ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                Text(ml('sheet_title'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(ml('sheet_sub'), style: const TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.inkSoft)),
                const SizedBox(height: 14),
                for (final c in mine) _mineRow(ctx, Language.byCode(c)),
                const SizedBox(height: 16),
                Text(ml('add_lang'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 8),
                for (final l in others)
                  Tappable(
                    key: Key('lang_add_${l.code}'),
                    scale: 0.98,
                    onTap: () => appState.setTarget(l.code),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Row(children: [
                        LangFlag(lang: l.code, size: 26),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l.native, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.ink))),
                        const Icon(Icons.add_circle_outline_rounded, color: AppColors.teal, size: 22),
                      ]),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );

Widget _mineRow(BuildContext ctx, Language l) {
  final active = appState.targetLang == l.code;
  final lv = active ? appState.level : (appState.levels[l.code] ?? 'A2');
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Tappable(
      key: Key('lang_mine_${l.code}'),
      scale: 0.98,
      onTap: () {
        if (!active) appState.setTarget(l.code);
        Navigator.of(ctx).pop();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: active ? AppColors.teal.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? AppColors.teal : AppColors.line, width: active ? 1.6 : 1.2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            LangFlag(lang: l.code, size: 28),
            const SizedBox(width: 12),
            Expanded(child: Text(l.native, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.ink))),
            if (active) const Icon(Icons.check_circle_rounded, color: AppColors.teal, size: 22) else Tag(text: lv, color: AppColors.teal),
            if (appState.targetLangs.length > 1)
              IconButton(
                tooltip: ml('remove'),
                visualDensity: VisualDensity.compact,
                onPressed: () => appState.toggleTarget(l.code),
                icon: const Icon(Icons.close_rounded, size: 20, color: AppColors.inkFaint),
              )
            else
              const SizedBox(width: 8),
          ]),
          if (active) ...[
            const SizedBox(height: 10),
            Row(children: [
              for (final v in const ['A1', 'A2', 'B1', 'B2'])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: PillChip(label: v, selected: appState.level == v, dense: true, accent: AppColors.teal, onTap: () => appState.setLevel(v)),
                ),
            ]),
          ],
        ]),
      ),
    ),
  );
}
