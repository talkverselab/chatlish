import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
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
  static List<(String, String, String, String)> get _axes => [
        ('E', tr('외향', 'Extravert', ja: '外向', zh: '外向', tw: '外向'), 'I', tr('내향', 'Introvert', ja: '内向', zh: '内向', tw: '內向')),
        ('S', tr('감각', 'Sensing', ja: '感覚', zh: '实感', tw: '實感'), 'N', tr('직관', 'Intuitive', ja: '直観', zh: '直觉', tw: '直覺')),
        ('T', tr('사고', 'Thinking', ja: '思考', zh: '思考', tw: '思考'), 'F', tr('감정', 'Feeling', ja: '感情', zh: '情感', tw: '情感')),
        ('J', tr('판단', 'Judging', ja: '判断', zh: '判断', tw: '判斷'), 'P', tr('인식', 'Perceiving', ja: '知覚', zh: '感知', tw: '感知')),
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
                  Text(tr('AI 친구 성격', 'AI friend personality', ja: 'AIフレンドの性格', zh: 'AI朋友的性格', tw: 'AI朋友的個性'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const Spacer(),
                  Tag(text: _type, color: AppColors.indigo, filled: true),
                ],
              ),
              const SizedBox(height: 4),
              Text(tr('성격만 바뀌고, 친구는 계속 학습 언어로만 말해요.', "Only the personality changes. Your friend still speaks only the language you're learning.",
                  ja: '変わるのは性格だけ。フレンドはこれまでどおり学習言語だけで話します。',
                  zh: '只会改变性格，朋友仍然只用你的学习语言说话。',
                  tw: '只會改變個性，朋友仍然只用你的學習語言說話。'),
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 14),
              for (var i = 0; i < _axes.length; i++) ...[
                _axisRow(i),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 6),
              GradientButton(label: tr('이 성격으로 대화하기', 'Chat with this personality',
                  ja: 'この性格で話す',
                  zh: '用这个性格聊天',
                  tw: '用這個個性聊天'), onTap: () => Navigator.pop(context, _type)),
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
