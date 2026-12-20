import 'package:flutter/material.dart';

import '../../services/points_service.dart';
import '../../theme/app_colors.dart';
import 'points_strings.dart';

/// 포인트(2026-12-20): 잔액 · 오늘 받을 수 있는 것 · 보너스 · 할인 단계(예고). 숫자는 전부 서버가 준 값이다.
class PointsScreen extends StatefulWidget {
  const PointsScreen({super.key});

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  @override
  void initState() {
    super.initState();
    points.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(PT.points(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
      ),
      body: ListenableBuilder(
        listenable: points,
        builder: (context, _) {
          final cap = points.rules.values.fold<int>(0, (s, x) => s + x);
          final todayBase = [for (final k in points.rules.keys) if (points.doneToday(k)) points.rules[k]!].fold<int>(0, (s, x) => s + x);
          final top = points.tiers.isEmpty ? 1500 : points.tiers.last.$1;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(colors: [AppColors.teal, AppColors.coral], begin: Alignment.topLeft, end: Alignment.bottomRight),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(PT.balance(), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(PT.p(points.balance), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (points.balance / top).clamp(0, 1).toDouble(),
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text([PT.today(todayBase, cap), if (points.streak > 1) PT.streak(points.streak)].join(' · '),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                ]),
              ),
              const SizedBox(height: 22),
              _label(PT.howTitle()),
              _card([for (final k in points.rules.keys) _row(PT.kind(k), points.rules[k]!, points.doneToday(k))]),
              const SizedBox(height: 18),
              _label(PT.bonusTitle()),
              _card([for (final k in points.bonus.keys) _row(PT.kind(k), points.bonus[k]!, points.doneToday(k))]),
              const SizedBox(height: 18),
              _label(PT.useTitle()),
              _card([
                for (final (pts, off) in points.tiers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(children: [
                      Icon(points.balance >= pts ? Icons.check_circle_rounded : Icons.circle_outlined, size: 20, color: points.balance >= pts ? AppColors.tealDeep : AppColors.inkFaint),
                      const SizedBox(width: 10),
                      Expanded(child: Text(PT.tier(pts, off), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink))),
                    ]),
                  ),
                if (!points.redeem)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: Text(PT.useSoon(), style: const TextStyle(fontSize: 12.5, height: 1.5, color: AppColors.inkSoft)),
                  ),
              ]),
              const SizedBox(height: 16),
              if (points.expiring > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(PT.expiring(points.expiring), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.coralDeep)),
                ),
              Text('${PT.expire(points.keepDays)}\n${PT.device()}', style: const TextStyle(fontSize: 12.5, height: 1.55, color: AppColors.inkFaint)),
            ],
          );
        },
      ),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(t, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
      );

  Widget _card(List<Widget> rows) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows),
      );

  Widget _row(String title, int pts, bool done) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.circle_outlined, size: 20, color: done ? AppColors.tealDeep : AppColors.inkFaint),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w600, color: done ? AppColors.inkSoft : AppColors.ink))),
          const SizedBox(width: 8),
          Text('+${pts}P', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: done ? AppColors.inkFaint : AppColors.coralDeep)),
        ]),
      );
}
