import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// MBTI 성격 고르기 — 4축 토글. 페르소나는 이 성격으로 말투만 바꾸고 언어 규칙은 그대로.
/// 콜드스타트 한시 기능(HANDOFF 2026-10-19): 매칭이 돌면 역할 축소 예정이라 가볍게 둔다.
Future<String?> showMbtiSheet(BuildContext context, {required String current}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => _MbtiSheet(current: current),
  );
}

class _MbtiSheet extends StatefulWidget {
  const _MbtiSheet({required this.current});
  final String current;

  @override
  State<_MbtiSheet> createState() => _MbtiSheetState();
}

class _MbtiSheetState extends State<_MbtiSheet> {
  static const _axes = <(String, String, String, String)>[
    ('E', '외향', 'I', '내향'),
    ('S', '감각', 'N', '직관'),
    ('T', '사고', 'F', '감정'),
    ('J', '판단', 'P', '인식'),
  ];
  late final List<String> _pick = widget.current.length == 4
      ? widget.current.toUpperCase().split('')
      : ['E', 'N', 'F', 'P'];

  String get _type => _pick.join();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text('AI 친구 성격',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const Spacer(),
                  Tag(text: _type, color: AppColors.indigo, filled: true),
                ],
              ),
              const SizedBox(height: 4),
              Text('성격만 바뀌고, 친구는 계속 학습 언어로만 말해요.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 14),
              for (var i = 0; i < _axes.length; i++) ...[
                _axisRow(i),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              GradientButton(label: '이 성격으로 대화하기', onTap: () => Navigator.pop(context, _type)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _axisRow(int i) {
    final a = _axes[i];
    Widget side(String letter, String label) {
      final on = _pick[i] == letter;
      return Expanded(
        child: Tappable(
          onTap: () => setState(() => _pick[i] = letter),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.ink : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('$letter · $label',
                style: TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800, color: on ? Colors.white : AppColors.inkSoft)),
          ),
        ),
      );
    }

    return Row(children: [side(a.$1, a.$2), const SizedBox(width: 8), side(a.$3, a.$4)]);
  }
}
